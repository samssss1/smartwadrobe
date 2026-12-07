<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, Notifiable;

    protected $fillable = [
        'name', 'username', 'email', 'password',
        'is_pro', 'plan_tier', 'plan_audience', 'plan_months',
        'plan_price_paid', 'payment_method',
        'pro_started_at', 'pro_ends_at',
    ];

    protected $hidden = ['password', 'remember_token'];

    // ikut tampil di JSON user
    protected $appends = ['avatar_url'];

    protected function casts(): array
    {
        return [
            'password' => 'hashed',
            'is_pro' => 'boolean',
            'plan_months' => 'integer',
            'plan_price_paid' => 'integer',
            'pro_started_at' => 'datetime',
            'pro_ends_at' => 'datetime',
        ];
    }

    /**
     * URL foto profil (null kalau belum ada).
     * File disimpan di storage/app/public/avatars/{id}, tanpa kolom baru.
     */
    protected function avatarUrl(): Attribute
    {
        return Attribute::get(function () {
            $path = 'avatars/' . $this->id;
            $disk = Storage::disk('public');

            if (! $disk->exists($path)) {
                return null;
            }

            return url('/api/avatars/' . $this->id) . '?v=' . $disk->lastModified($path);
        });
    }
}
