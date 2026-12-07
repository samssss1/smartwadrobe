<?php

namespace App\Http\Controllers;

use App\Models\SensorReading;
use Throwable;

class SensorController extends Controller
{
    /**
     * Pembacaan sensor simulasi sebagai fallback jika tabel sensor_readings
     * belum memiliki data dari perangkat ESP / MQTT.
     */
    public static function simulatedReading(): array
    {
        $t = time();
        $k = intdiv($t, 3);

        $noise = fn (float $seed) => sin($k * $seed) * 0.5;

        return [
            'temperature' => round(28 + 3 * sin($t / 60) + $noise(12.9898), 1),
            'humidity'    => round(62 + 6 * sin($t / 45 + 1) + $noise(78.233), 1),
            // Nilai mentah ADC 12-bit ESP32 (0 - 4095), udara bersih normal di kisaran ~650 - 930 ADC
            'air_quality' => round(780 + 140 * sin($t / 80 + 2) + $noise(37.719) * 25),
        ];
    }

    /**
     * Mengambil data sensor terbaru dari database untuk fitur kontrol otomatis
     * (Peltier, Buzzer, Exhaust Fan), atau fallback simulasi bila belum ada data.
     */
    public static function reading(): array
    {
        try {
            $reading = SensorReading::latest()->first();
            if ($reading) {
                return [
                    'temperature' => (float) $reading->temperature,
                    'humidity'    => (float) $reading->humidity,
                    'air_quality' => (float) $reading->air_quality,
                ];
            }
        } catch (Throwable) {
            // Gunakan fallback simulasi jika tabel belum siap
        }

        return self::simulatedReading();
    }

    /**
     * API untuk menampilkan data sensor terbaru.
     */
    public function index()
    {
        try {
            $reading = SensorReading::latest()->first();
            if ($reading) {
                return response()->json([
                    'temperature' => (float) $reading->temperature,
                    'humidity'    => (float) $reading->humidity,
                    'air_quality' => (float) $reading->air_quality,
                    'updated_at'  => $reading->updated_at?->toIso8601String() ?? now()->toIso8601String(),
                ]);
            }
        } catch (Throwable) {
            // Fallback ke simulasi
        }

        return response()->json(self::simulatedReading() + [
            'updated_at' => now()->toIso8601String(),
        ]);
    }
}
