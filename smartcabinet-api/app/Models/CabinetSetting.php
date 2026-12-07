<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class CabinetSetting extends Model
{
    protected $fillable = [
        'user_id',
        'temperature',
        'humidity',
        'air_quality',
    ];

    protected function casts(): array
    {
        return [
            'temperature' => 'integer',
            'humidity'    => 'integer',
            'air_quality' => 'integer',
        ];
    }
}
