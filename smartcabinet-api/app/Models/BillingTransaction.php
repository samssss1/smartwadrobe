<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class BillingTransaction extends Model
{
    protected $fillable = [
        'user_id',
        'invoice_code',
        'description',
        'amount',
        'status',
        'billed_at',
    ];

    protected function casts(): array
    {
        return [
            'amount'    => 'integer',
            'billed_at' => 'datetime',
        ];
    }
}
