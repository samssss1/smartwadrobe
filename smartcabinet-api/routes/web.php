<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    $appHtml = public_path('app.html');
    if (is_file($appHtml)) {
        return response(file_get_contents($appHtml), 200, [
            'Content-Type' => 'text/html; charset=UTF-8',
            'Cache-Control' => 'no-cache',
        ]);
    }

    return view('welcome');
});
