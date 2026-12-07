<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ActuatorLog extends Model
{
    protected $fillable = [
        'user_id',
        'device_id',
        'source',
        'lamp',
        'peltier',
        'buzzer',
        'fan',
        'mode',
        'payload',
    ];

    protected function casts(): array
    {
        return [
            'lamp'    => 'boolean',
            'peltier' => 'boolean',
            'buzzer'  => 'boolean',
            'fan'     => 'boolean',
            'payload' => 'array',
        ];
    }
}
