<?php

namespace App\Http\Controllers;

use App\Models\ActuatorLog;
use App\Models\CabinetControl;
use App\Services\IotConfigService;
use Illuminate\Http\Request;

class ControlController extends Controller
{
    private const DEVICES = ['lamp', 'peltier', 'buzzer', 'fan'];

    private function recordFor($user): CabinetControl
    {
        return CabinetControl::firstOrCreate(
            ['user_id' => $user->id],
            [
                'device_id' => (string) config('iot.device_id', 'device1'),
                'lamp'      => false,
                'peltier'   => false,
                'buzzer'    => false,
                'fan'       => false,
                'mode'      => 'manual',
            ]
        );
    }

    private function effective(CabinetControl $ctrl, $user): array
    {
        $state = [
            'lamp'    => (bool) $ctrl->lamp,
            'peltier' => (bool) $ctrl->peltier,
            'buzzer'  => (bool) $ctrl->buzzer,
            'fan'     => (bool) $ctrl->fan,
        ];

        // Bila mode otomatis & broker MQTT belum aktif (lokal/API mode),
        // hitung status otomatis berdasarkan pembacaan sensor & batas di database.
        if ($ctrl->mode === 'auto' && ! config('iot.mqtt_enabled', false)) {
            $r = SensorController::reading();
            $t = SettingsController::thresholdsFor($user);

            // Lampu Pijar otomatis aktif bila suhu kabinet terlalu dingin (< batas - 8°C, min 20°C)
            // atau saat pintu lemari terdeteksi dibuka oleh pemilik.
            $coldThreshold = max(20, $t['temperature'] - 8);
            $doorOpen = ! empty($r['door_open']);

            $state['lamp']    = ($r['temperature'] < $coldThreshold) || $doorOpen;
            $state['peltier'] = $r['temperature'] > $t['temperature'];
            $state['buzzer']  = $r['air_quality'] > $t['air_quality'];
            $state['fan']     = $r['humidity'] > $t['humidity'];
        }

        return $state + ['mode' => $ctrl->mode];
    }

    public function index(Request $request)
    {
        $user = $request->user();
        $ctrl = $this->recordFor($user);

        return response()->json($this->effective($ctrl, $user));
    }

    public function update(Request $request, string $device)
    {
        if ($device === 'led') {
            $device = 'lamp';
        }
        abort_unless(in_array($device, self::DEVICES, true), 404);

        $user = $request->user();
        $ctrl = $this->recordFor($user);

        if ($ctrl->mode === 'auto') {
            return response()->json([
                'message' => 'Perangkat ini diatur otomatis. Ubah ke Mode Manual dulu.',
            ], 409);
        }

        $data = $request->validate([
            'state' => ['required', 'boolean'],
        ]);

        $ctrl->update([$device => (bool) $data['state']]);

        $effective = $this->effective($ctrl->fresh(), $user);

        ActuatorLog::create([
            'user_id'   => $user->id,
            'device_id' => $ctrl->device_id,
            'source'    => 'api',
            'lamp'      => $effective['lamp'],
            'peltier'   => $effective['peltier'],
            'buzzer'    => $effective['buzzer'],
            'fan'       => $effective['fan'],
            'mode'      => $effective['mode'],
            'payload'   => [$device => (bool) $data['state']],
        ]);

        // === [TANDA ESP32] Format JSON perintah kontrol ke ESP32 ===
        IotConfigService::publish(
            (string) config('iot.topics.control'),
            [$device => (bool) $data['state']]
        );

        return response()->json($effective);
    }

    public function mode(Request $request)
    {
        $data = $request->validate([
            'mode' => ['required', 'in:auto,manual'],
        ]);

        $user = $request->user();
        $ctrl = $this->recordFor($user);

        if ($data['mode'] === 'manual' && $ctrl->mode === 'auto') {
            $eff = $this->effective($ctrl, $user);
            $ctrl->fill([
                'lamp'    => $eff['lamp'],
                'peltier' => $eff['peltier'],
                'buzzer'  => $eff['buzzer'],
                'fan'     => $eff['fan'],
            ]);
        }

        $ctrl->mode = $data['mode'];
        $ctrl->save();

        $effective = $this->effective($ctrl, $user);
        $thresholds = SettingsController::thresholdsFor($user);

        ActuatorLog::create([
            'user_id'   => $user->id,
            'device_id' => $ctrl->device_id,
            'source'    => 'api',
            'lamp'      => $effective['lamp'],
            'peltier'   => $effective['peltier'],
            'buzzer'    => $effective['buzzer'],
            'fan'       => $effective['fan'],
            'mode'      => $effective['mode'],
            'payload'   => ['mode' => $data['mode']] + $thresholds,
        ]);

        // === [TANDA ESP32] Format JSON mode + batas otomatis ke ESP32 ===
        IotConfigService::publish(
            (string) config('iot.topics.control'),
            [
                'mode' => $data['mode'],
                'temp' => $thresholds['temperature'],
                'hum'  => $thresholds['humidity'],
                'air'  => $thresholds['air_quality'],
            ],
            true
        );

        return response()->json($effective);
    }
}
