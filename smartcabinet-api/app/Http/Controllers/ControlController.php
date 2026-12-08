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
        // Gunakan status kontrol perangkat terbaru lintas sesi bila ada untuk device_id yang sama,
        // atau buat record baru milik user ini agar selalu sinkron dengan laporan MQTT ESP32.
        $deviceId = (string) config('iot.device_id', 'device1');
        $ctrl = CabinetControl::firstOrCreate(
            ['user_id' => $user->id],
            [
                'device_id' => $deviceId,
                'lamp'      => false,
                'peltier'   => false,
                'buzzer'    => false,
                'fan'       => false,
                'mode'      => 'manual',
            ]
        );

        return $ctrl;
    }

    /**
     * Menghitung status efektif aktuator yang sedang menyala di lemari:
     * - Jika mode 'manual': mengikuti status tersimpan di database.
     * - Jika mode 'auto':
     *     1) Bila ESP32 baru saja melaporkan status relai fisiknya lewat MQTT (<= 25 detik terakhir),
     *        gunakan status fisik nyata dari laporan MQTT tersebut.
     *     2) Bila ESP32 hanya mengirim pembacaan sensor (tanpa paket /status),
     *        hitung status otomatis berdasarkan sensor terbaru & batas Pengaturan.
     */
    private function effective(CabinetControl $ctrl, $user): array
    {
        $state = [
            'lamp'    => (bool) $ctrl->lamp,
            'peltier' => (bool) $ctrl->peltier,
            'buzzer'  => (bool) $ctrl->buzzer,
            'fan'     => (bool) $ctrl->fan,
        ];

        if ($ctrl->mode === 'auto') {
            $latestMqttStatus = ActuatorLog::query()
                ->where('device_id', $ctrl->device_id)
                ->where('source', 'mqtt')
                ->where('created_at', '>=', now()->subSeconds(25))
                ->latest('id')
                ->first();

            if ($latestMqttStatus) {
                $state = [
                    'lamp'    => (bool) $latestMqttStatus->lamp,
                    'peltier' => (bool) $latestMqttStatus->peltier,
                    'buzzer'  => (bool) $latestMqttStatus->buzzer,
                    'fan'     => (bool) $latestMqttStatus->fan,
                ];
            } else {
                $r = SensorController::reading();
                $t = SettingsController::thresholdsFor($user);

                // Lampu Pijar aktif bila suhu dalam lemari terlalu dingin (< batas - 8°C, min 20°C)
                // atau saat pintu lemari dibuka.
                $coldThreshold = max(20, $t['temperature'] - 8);
                $doorOpen = ! empty($r['door_open']);

                $state['lamp']    = ($r['temperature'] < $coldThreshold) || $doorOpen;
                $state['peltier'] = $r['temperature'] > $t['temperature'];
                $state['buzzer']  = $r['air_quality'] > $t['air_quality'];
                $state['fan']     = $r['humidity'] > $t['humidity'];
            }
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

        $newState = (bool) $data['state'];

        // Sinkronkan semua baris kontrol untuk device_id yang sama agar multi-sesi selalu selaras
        CabinetControl::where('device_id', $ctrl->device_id)
            ->update([$device => $newState]);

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
            'payload'   => [$device => $newState],
        ]);

        // === [TANDA ESP32] Kirim status lengkap di mode manual agar relai fisik ESP32 100% sinkron ===
        IotConfigService::publish(
            (string) config('iot.topics.control'),
            [
                'mode'    => 'manual',
                'lamp'    => $effective['lamp'],
                'peltier' => $effective['peltier'],
                'fan'     => $effective['fan'],
                'buzzer'  => $effective['buzzer'],
                $device   => $newState,
            ],
            true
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

        // Saat berpindah dari Otomatis ke Manual, kunci status nyata relai saat ini
        // ke dalam database DAN kirim langsung ke ESP32 agar tombol UI = kondisi fisik nyata!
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

        CabinetControl::where('device_id', $ctrl->device_id)->update([
            'mode'    => $ctrl->mode,
            'lamp'    => (bool) $ctrl->lamp,
            'peltier' => (bool) $ctrl->peltier,
            'buzzer'  => (bool) $ctrl->buzzer,
            'fan'     => (bool) $ctrl->fan,
        ]);

        $effective = $this->effective($ctrl->fresh(), $user);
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
            'payload'   => ['mode' => $data['mode']] + $effective + $thresholds,
        ]);

        // === [TANDA ESP32] Kirim mode BESERTA status seluruh relai agar tidak pernah terbalik saat pindah Auto -> Manual ===
        $mqttPayload = [
            'mode'    => $effective['mode'],
            'lamp'    => $effective['lamp'],
            'peltier' => $effective['peltier'],
            'fan'     => $effective['fan'],
            'buzzer'  => $effective['buzzer'],
            'temp'    => $thresholds['temperature'],
            'hum'     => $thresholds['humidity'],
            'air'     => $thresholds['air_quality'],
        ];

        IotConfigService::publish(
            (string) config('iot.topics.control'),
            $mqttPayload,
            true
        );

        return response()->json($effective);
    }
}
