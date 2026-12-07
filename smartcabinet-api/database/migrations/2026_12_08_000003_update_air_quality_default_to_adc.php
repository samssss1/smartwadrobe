<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('cabinet_settings')) {
            // Perbarui ambang default lama (200 ppm) ke ambang default nilai mentah ADC 12-bit ESP32 (1800 ADC)
            DB::table('cabinet_settings')
                ->where('air_quality', 200)
                ->update(['air_quality' => 1800]);
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('cabinet_settings')) {
            DB::table('cabinet_settings')
                ->where('air_quality', 1800)
                ->update(['air_quality' => 200]);
        }
    }
};
