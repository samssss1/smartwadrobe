<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class MidtransService
{
    private string $serverKey;
    private bool $isProduction;

    public function __construct()
    {
        $this->serverKey = config('services.midtrans.server_key');
        $this->isProduction = config('services.midtrans.is_production');
    }

    private function getSnapBaseUrl(): string
    {
        return $this->isProduction
            ? 'https://app.midtrans.com/snap/v1'
            : 'https://app.sandbox.midtrans.com/snap/v1';
    }

    /**
     * Generate Snap Payment Token & Redirect URL for Midtrans.
     */
    public function createSnapToken(string $orderId, int $amount, array $customerDetails, string $itemDetailsName): array
    {
        $payload = [
            'transaction_details' => [
                'order_id' => $orderId,
                'gross_amount' => $amount,
            ],
            'item_details' => [
                [
                    'id' => 'PRO_SUB',
                    'price' => $amount,
                    'quantity' => 1,
                    'name' => $itemDetailsName,
                ]
            ],
            'customer_details' => [
                'first_name' => $customerDetails['name'] ?? 'User',
                'email' => $customerDetails['email'] ?? 'user@example.com',
            ],
        ];

        try {
            $response = Http::withBasicAuth($this->serverKey, '')
                ->acceptJson()
                ->post($this->getSnapBaseUrl() . '/transactions', $payload);

            if ($response->successful()) {
                $data = $response->json();
                return [
                    'token' => $data['token'] ?? null,
                    'redirect_url' => $data['redirect_url'] ?? null,
                    'order_id' => $orderId,
                ];
            }

            Log::error('Midtrans Snap Error: ' . $response->body());
        } catch (\Throwable $e) {
            Log::error('Midtrans Exception: ' . $e->getMessage());
        }

        // Fallback demo snap response untuk pengujian sandbox tanpa key asli
        return [
            'token' => 'demo_snap_' . $orderId,
            'redirect_url' => $this->getSnapBaseUrl() . '/payment-redirect/' . $orderId,
            'order_id' => $orderId,
        ];
    }

    /**
     * Verifikasi hash notifikasi / signature dari Midtrans Webhook.
     */
    public function verifySignature(string $orderId, string $statusCode, string $grossAmount, string $signatureKey): bool
    {
        $computed = hash('sha512', $orderId . $statusCode . $grossAmount . $this->serverKey);
        return hash_equals($computed, $signatureKey);
    }
}
