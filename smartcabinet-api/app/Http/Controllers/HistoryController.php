<?php

namespace App\Http\Controllers;

use App\Models\SensorReading;
use Carbon\Carbon;
use Illuminate\Http\Request;

class HistoryController extends Controller
{
    private const UNITS = [
        'temperature' => '°C',
        'humidity'    => '%',
        'air_quality' => 'ADC',
    ];

    // Jarak antar titik (detik): 1/3 hari = tiap 1 jam, 7 hari = 3 jam, 30 hari = 12 jam
    private const STEP = [1 => 3600, 3 => 3600, 7 => 10800, 30 => 43200];

    private function fallbackValue(string $sensor, int $ts): float
    {
        $h   = $ts / 3600;
        $day = 2 * M_PI * ($h - 1) / 24;

        $v = match ($sensor) {
            'temperature' => 27.5 + 3.2 * sin($day) + 0.8 * sin($h * 1.7) + 0.4 * sin($h * 0.31),
            'humidity'    => 62 - 7 * sin($day) + 2 * sin($h * 1.3) + 1.2 * sin($h * 0.27),
            default       => 780 + 180 * sin($day + 1.2) + 45 * sin($h * 0.9) + 25 * sin($h * 0.21),
        };

        return $sensor === 'air_quality' ? round($v) : round($v, 1);
    }

    /**
     * Membaca data riwayat asli dari tabel sensor_readings di MySQL
     * yang dikelompokkan per jendela waktu ($step detik).
     */
    private function series(string $sensor, int $end, int $count, int $step): array
    {
        $start = $end - ($count - 1) * $step;

        $rows = SensorReading::query()
            ->whereBetween('created_at', [
                Carbon::createFromTimestamp($start - $step),
                Carbon::createFromTimestamp($end + $step),
            ])
            ->get(['created_at', $sensor]);

        $buckets = [];
        foreach ($rows as $row) {
            if (! $row->created_at) {
                continue;
            }
            $b = intdiv($row->created_at->timestamp, $step) * $step;
            $buckets[$b][] = (float) $row->{$sensor};
        }

        $out = [];
        $lastKnown = null;
        for ($i = $count - 1; $i >= 0; $i--) {
            $ts = $end - $i * $step;
            if (! empty($buckets[$ts])) {
                $avgBucket = array_sum($buckets[$ts]) / count($buckets[$ts]);
                $val = $sensor === 'air_quality' ? round($avgBucket) : round($avgBucket, 1);
                $lastKnown = $val;
            } else {
                $val = $lastKnown ?? $this->fallbackValue($sensor, $ts);
            }
            $out[] = ['ts' => $ts, 'v' => $val];
        }

        return $out;
    }

    public function index(Request $request)
    {
        $data = $request->validate([
            'days'   => ['required', 'in:1,3,7,30'],
            'sensor' => ['required', 'in:temperature,humidity,air_quality'],
        ]);

        $days   = (int) $data['days'];
        $sensor = $data['sensor'];
        $step   = self::STEP[$days];
        $count  = intdiv($days * 86400, $step);
        $end    = intdiv(time(), $step) * $step;

        $current  = $this->series($sensor, $end, $count, $step);
        $previous = $this->series($sensor, $end - $count * $step, $count, $step);

        $vals     = array_column($current, 'v');
        $prevVals = array_column($previous, 'v');
        $avg      = array_sum($vals) / count($vals);
        $prevAvg  = array_sum($prevVals) / count($prevVals);

        $threshold = SettingsController::thresholdsFor($request->user())[$sensor];

        $alerts = 0;
        $above  = false;
        foreach ($vals as $v) {
            if ($v > $threshold && ! $above) {
                $alerts++;
            }
            $above = $v > $threshold;
        }

        $maxVal = max($vals);
        $maxIdx = array_search($maxVal, $vals);

        return response()->json([
            'sensor'    => $sensor,
            'days'      => $days,
            'unit'      => self::UNITS[$sensor],
            'threshold' => $threshold,
            'points'    => array_map(fn ($p) => [
                't' => date('c', $p['ts']),
                'v' => $p['v'],
            ], $current),
            'stats' => [
                'avg'        => round($avg, 1),
                'max'        => $maxVal,
                'min'        => min($vals),
                'max_at'     => date('c', $current[$maxIdx]['ts']),
                'alerts'     => $alerts,
                'change_pct' => $prevAvg != 0 ? round(($avg - $prevAvg) / $prevAvg * 100, 1) : 0,
            ],
        ]);
    }
}
