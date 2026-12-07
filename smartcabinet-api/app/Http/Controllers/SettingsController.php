<?php

namespace App\Http\Controllers;

use App\Models\CabinetSetting;
use App\Services\IotConfigService;
use Illuminate\Http\Request;

class SettingsController extends Controller
{
    public const DEFAULTS = [
        'temperature' => 30,
        'humidity'    => 70,
        'air_quality' => 1800,
    ];

    /** Batas otomatisasi milik user dari database MySQL. */
    public static function thresholdsFor($user): array
    {
        $row = CabinetSetting::firstOrCreate(
            ['user_id' => $user->id],
            self::DEFAULTS
        );

        return [
            'temperature' => (int) $row->temperature,
            'humidity'    => (int) $row->humidity,
            'air_quality' => (int) $row->air_quality,
        ];
    }

    public function show(Request $request)
    {
        return response()->json(self::thresholdsFor($request->user()));
    }

    public function update(Request $request)
    {
        $data = $request->validate([
            'temperature' => ['required', 'integer', 'between:15,45'],
            'humidity'    => ['required', 'integer', 'between:30,90'],
            'air_quality' => ['required', 'integer', 'between:100,4095'],
        ]);

        $user = $request->user();

        CabinetSetting::updateOrCreate(
            ['user_id' => $user->id],
            $data
        );

        // Kirim juga batas baru ke broker MQTT jika MQTT aktif
        IotConfigService::publish(
            (string) config('iot.topics.control'),
            [
                'temp' => $data['temperature'],
                'hum'  => $data['humidity'],
                'air'  => $data['air_quality'],
            ],
            true
        );

        return response()->json(self::thresholdsFor($user));
    }
}
