@echo off
title SmartCabinet Server (Web + API + SQLite)
cd /d "%~dp0smartcabinet-api\public"
echo [SmartCabinet] Menjalankan Aplikasi + API (SQLite) di http://localhost:8000 ...
start "" "http://localhost:8000"
"D:\laragon\bin\php\php-8.5.7-Win32-vs17-x64\php.exe" -d extension_dir="D:\laragon\bin\php\php-8.5.7-Win32-vs17-x64\ext" -d extension=pdo_sqlite -S 0.0.0.0:8000 "..\vendor\laravel\framework\src\Illuminate\Foundation\resources\server.php"
