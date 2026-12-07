<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\ControlController;
use App\Http\Controllers\HistoryController;
use App\Http\Controllers\ProfileController;
use App\Http\Controllers\SensorController;
use App\Http\Controllers\SettingsController;
use App\Http\Controllers\SubscriptionController;
use App\Http\Middleware\SyncSubscription;
use Illuminate\Support\Facades\Route;

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);
Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);
Route::post('/verify-reset-code', [AuthController::class, 'verifyResetCode']);
Route::post('/reset-password', [AuthController::class, 'resetPassword']);
Route::get('/avatars/{id}', [ProfileController::class, 'avatar']); // foto profil (publik)

Route::middleware(['auth:sanctum', SyncSubscription::class])->group(function () {
    Route::get('/me', [ProfileController::class, 'show']);
    Route::put('/profile', [ProfileController::class, 'update']);
    Route::post('/profile/photo', [ProfileController::class, 'uploadPhoto']);
    Route::delete('/profile/photo', [ProfileController::class, 'deletePhoto']);
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/sensors', [SensorController::class, 'index']);
    Route::get('/controls', [ControlController::class, 'index']);
    Route::put('/controls/{device}', [ControlController::class, 'update']);
    Route::put('/mode', [ControlController::class, 'mode']);

    Route::get('/history', [HistoryController::class, 'index']);
    Route::get('/settings', [SettingsController::class, 'show']);
    Route::put('/settings', [SettingsController::class, 'update']);

    Route::post('/subscription', [SubscriptionController::class, 'subscribe']);
    Route::delete('/subscription', [SubscriptionController::class, 'cancel']);
    Route::post('/subscription/simulate-renewal', [SubscriptionController::class, 'simulateRenewal']);
    Route::post('/subscription/reset', [SubscriptionController::class, 'reset']);
    Route::get('/billing', [SubscriptionController::class, 'billing']);
});
