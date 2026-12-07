<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CabinetControl extends Model
{
    protected $fillable = [
        'user_id',
        'device_id',
        'lamp',
        'peltier',
        'buzzer',
        'fan',
        'mode',
    ];

    protected function casts(): array
    {
        return [
            'lamp'    => 'boolean',
            'peltier' => 'boolean',
            'buzzer'  => 'boolean',
            'fan'     => 'boolean',
        ];
    }
}
