<?php

namespace App\Http\Middleware;

use App\Http\Controllers\SubscriptionController;
use Closure;
use Illuminate\Http\Request;

/**
 * Setiap request user yang sudah login: perpanjang langganan Pro
 * yang sudah lewat tanggal (simulasi auto-renew).
 */
class SyncSubscription
{
    public function handle(Request $request, Closure $next)
    {
        if ($user = $request->user()) {
            SubscriptionController::syncRenewal($user);
        }

        return $next($request);
    }
}
