<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('sensor_readings', function (Blueprint $table) {
            if (! Schema::hasColumn('sensor_readings', 'device_id')) {
                $table->string('device_id', 64)->default('device1')->after('id')->index();
            }
            $table->index('created_at');
        });

        Schema::create('cabinet_controls', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('device_id', 64)->default('device1');
            $table->boolean('lamp')->default(false);
            $table->boolean('peltier')->default(false);
            $table->boolean('buzzer')->default(false);
            $table->boolean('fan')->default(false);
            $table->string('mode', 16)->default('manual');
            $table->timestamps();
        });

        Schema::create('actuator_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('device_id', 64)->default('device1')->index();
            $table->string('source', 32)->default('api'); // api, mqtt, auto
            $table->boolean('lamp')->default(false);
            $table->boolean('peltier')->default(false);
            $table->boolean('buzzer')->default(false);
            $table->boolean('fan')->default(false);
            $table->string('mode', 16)->default('manual');
            $table->json('payload')->nullable();
            $table->timestamps();
            $table->index('created_at');
        });

        Schema::create('cabinet_settings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->integer('temperature')->default(30);
            $table->integer('humidity')->default(70);
            $table->integer('air_quality')->default(200);
            $table->timestamps();
        });

        Schema::create('billing_transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('invoice_code', 40)->unique();
            $table->string('description');
            $table->integer('amount');
            $table->string('status', 32)->default('Berhasil');
            $table->timestamp('billed_at')->useCurrent();
            $table->timestamps();
            $table->index(['user_id', 'billed_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('billing_transactions');
        Schema::dropIfExists('cabinet_settings');
        Schema::dropIfExists('actuator_logs');
        Schema::dropIfExists('cabinet_controls');

        Schema::table('sensor_readings', function (Blueprint $table) {
            $table->dropIndex(['created_at']);
            if (Schema::hasColumn('sensor_readings', 'device_id')) {
                $table->dropColumn('device_id');
            }
        });
    }
};
