<?php

namespace App\Http\Controllers;

use App\Models\BillingTransaction;
use Illuminate\Http\Request;

class SubscriptionController extends Controller
{
    /**
     * Katalog harga resmi (100% sinkron dengan PlanCatalog di Flutter):
     * [tier][audience]['normal'] = harga normal / bln setelah periode promo
     * [tier][audience]['monthly'][months] = harga promo / bln untuk durasi 1, 3, 6, 12 bulan
     */
    public const PRICING = [
        'basic' => [
            'individual' => [
                'normal'  => 25000,
                'monthly' => [1 => 14000, 3 => 12000, 6 => 10500, 12 => 9000],
            ],
            'family' => [
                'normal'  => 40000,
                'monthly' => [1 => 22000, 3 => 19000, 6 => 17000, 12 => 14500],
            ],
        ],
        'pro' => [
            'individual' => [
                'normal'  => 50000,
                'monthly' => [1 => 23000, 3 => 20000, 6 => 17500, 12 => 15000],
            ],
            'family' => [
                'normal'  => 80000,
                'monthly' => [1 => 37000, 3 => 32000, 6 => 28000, 12 => 24000],
            ],
        ],
        'max' => [
            'individual' => [
                'normal'  => 85000,
                'monthly' => [1 => 40500, 3 => 35000, 6 => 31000, 12 => 26500],
            ],
            'family' => [
                'normal'  => 136000,
                'monthly' => [1 => 64500, 3 => 56000, 6 => 49500, 12 => 42000],
            ],
        ],
    ];

    public static function tierLabel(string $tier): string
    {
        return match ($tier) {
            'basic' => 'Basic',
            'max'   => 'Max',
            default => 'Pro',
        };
    }

    public static function audienceLabel(string $audience): string
    {
        return $audience === 'family' ? 'Keluarga' : 'Individu';
    }

    public static function quote(string $tier, string $audience, int $months): array
    {
        $normTier = array_key_exists($tier, self::PRICING) ? $tier : 'pro';
        $normAud  = $audience === 'family' ? 'family' : 'individual';
        $normMon  = in_array($months, [1, 3, 6, 12], true) ? $months : 3;

        $entry   = self::PRICING[$normTier][$normAud];
        $monthly = $entry['monthly'][$normMon];
        $normal  = $entry['normal'];
        $total   = $monthly * $normMon;
        $discPct = (int) round((($normal - $monthly) / $normal) * 100);

        return [
            'tier'             => $normTier,
            'audience'         => $normAud,
            'months'           => $normMon,
            'monthly_price'    => $monthly,
            'normal_monthly'   => $normal,
            'total_bill'       => $total,
            'discount_percent' => $discPct,
        ];
    }

    private static function addBill($user, string $description, int $amount, $date): void
    {
        BillingTransaction::create([
            'user_id'      => $user->id,
            'invoice_code' => uniqid('inv_'),
            'description'  => $description,
            'amount'       => $amount,
            'status'       => 'Berhasil',
            'billed_at'    => $date,
        ]);
    }

    public static function syncRenewal($user): void
    {
        if (! $user->is_pro || ! $user->pro_ends_at) {
            return;
        }

        $tier     = $user->plan_tier ?: 'pro';
        $audience = $user->plan_audience ?: 'individual';
        $q        = self::quote($tier, $audience, 1);
        $normal   = $q['normal_monthly'];
        $tLabel   = self::tierLabel($q['tier']);
        $aLabel   = self::audienceLabel($q['audience']);

        $ends    = $user->pro_ends_at->copy();
        $changed = false;
        $guard   = 0;

        while ($ends->lte(now()) && $guard++ < 36) {
            self::addBill(
                $user,
                "Perpanjangan Paket {$tLabel} ({$aLabel}) • 1 bln",
                $normal,
                $ends
            );
            $ends    = $ends->copy()->addMonth();
            $changed = true;
        }

        if ($changed) {
            $user->update([
                'pro_ends_at'     => $ends,
                'plan_months'     => 1,
                'plan_price_paid' => $normal,
            ]);
        }
    }

    public function subscribe(Request $request)
    {
        $validated = $request->validate([
            'tier'           => ['nullable', 'string', 'in:basic,pro,max'],
            'audience'       => ['nullable', 'string', 'in:individual,family'],
            'months'         => ['nullable', 'integer', 'in:1,3,6,12'],
            'payment_method' => ['nullable', 'string', 'max:64'],
        ]);

        $user          = $request->user();
        $wasActive     = (bool) $user->is_pro;
        $tier          = $validated['tier'] ?? ($user->plan_tier ?: 'pro');
        $audience      = $validated['audience'] ?? ($user->plan_audience ?: 'individual');
        $months        = (int) ($validated['months'] ?? ($user->plan_months ?: 3));
        $paymentMethod = trim((string) ($validated['payment_method'] ?? ($user->payment_method ?: 'GoPay')));
        if ($paymentMethod === '') {
            $paymentMethod = 'GoPay';
        }

        $q      = self::quote($tier, $audience, $months);
        $tLabel = self::tierLabel($q['tier']);
        $aLabel = self::audienceLabel($q['audience']);

        $user->update([
            'is_pro'          => true,
            'plan_tier'       => $q['tier'],
            'plan_audience'   => $q['audience'],
            'plan_months'     => $q['months'],
            'plan_price_paid' => $q['total_bill'],
            'payment_method'  => $paymentMethod,
            'pro_started_at'  => now(),
            'pro_ends_at'     => now()->addMonths($q['months']),
        ]);

        $prefix = $wasActive ? 'Pembaruan Paket' : 'Langganan Paket';
        $desc   = "{$prefix} {$tLabel} ({$aLabel}) • {$q['months']} bln — {$paymentMethod}";

        self::addBill($user, $desc, $q['total_bill'], now());

        return response()->json(['user' => $user->fresh()]);
    }

    public function cancel(Request $request)
    {
        $user = $request->user();

        $user->update([
            'is_pro'          => false,
            'pro_started_at'  => null,
            'pro_ends_at'     => null,
            'plan_price_paid' => null,
        ]);

        return response()->json(['user' => $user->fresh()]);
    }

    public function simulateRenewal(Request $request)
    {
        $user = $request->user();

        if ($user->is_pro) {
            $user->update(['pro_ends_at' => now()->subMinute()]);
            self::syncRenewal($user);
        }

        return response()->json(['user' => $user->fresh()]);
    }

    public function reset(Request $request)
    {
        $user = $request->user();

        $user->update([
            'is_pro'          => false,
            'plan_tier'       => 'pro',
            'plan_audience'   => 'individual',
            'plan_months'     => 3,
            'plan_price_paid' => null,
            'payment_method'  => null,
            'pro_started_at'  => null,
            'pro_ends_at'     => null,
        ]);

        BillingTransaction::where('user_id', $user->id)->delete();

        return response()->json(['user' => $user->fresh()]);
    }

    public function billing(Request $request)
    {
        $rows = BillingTransaction::where('user_id', $request->user()->id)
            ->orderByDesc('billed_at')
            ->orderByDesc('id')
            ->get()
            ->map(fn (BillingTransaction $b) => [
                'id'          => $b->invoice_code,
                'date'        => $b->billed_at?->toIso8601String() ?? $b->created_at?->toIso8601String(),
                'description' => $b->description,
                'amount'      => (int) $b->amount,
                'status'      => $b->status,
            ])
            ->values();

        return response()->json(['items' => $rows]);
    }
}
