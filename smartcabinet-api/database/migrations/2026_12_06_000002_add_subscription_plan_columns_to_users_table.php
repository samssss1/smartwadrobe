<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            if (! Schema::hasColumn('users', 'plan_tier')) {
                $table->string('plan_tier', 16)->default('pro')->after('is_pro');
            }
            if (! Schema::hasColumn('users', 'plan_audience')) {
                $table->string('plan_audience', 16)->default('individual')->after('plan_tier');
            }
            if (! Schema::hasColumn('users', 'plan_months')) {
                $table->integer('plan_months')->default(1)->after('plan_audience');
            }
            if (! Schema::hasColumn('users', 'plan_price_paid')) {
                $table->integer('plan_price_paid')->nullable()->after('plan_months');
            }
            if (! Schema::hasColumn('users', 'payment_method')) {
                $table->string('payment_method', 64)->nullable()->after('plan_price_paid');
            }
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            foreach (['payment_method', 'plan_price_paid', 'plan_months', 'plan_audience', 'plan_tier'] as $col) {
                if (Schema::hasColumn('users', $col)) {
                    $table->dropColumn($col);
                }
            }
        });
    }
};
