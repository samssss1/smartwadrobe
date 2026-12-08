<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Services\IotConfigService;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $data = $request->validate([
            'name'     => ['required', 'string', 'max:100'],
            'username' => ['required', 'string', 'min:3', 'max:30', 'alpha_dash', 'unique:users,username'],
            'email'    => ['required', 'email', 'unique:users,email'],
            'password' => ['required', Password::min(8)->mixedCase()->numbers()->symbols()],
        ]);

        $user = User::create($data);
        $token = $user->createToken('mobile')->plainTextToken;

        return response()->json([
            'user'  => $user,
            'token' => $token,
            'iot'   => IotConfigService::clientPayload($request),
        ], 201);
    }

    public function login(Request $request)
    {
        $request->validate([
            'login'    => ['required', 'string'],
            'password' => ['required', 'string'],
        ]);

        $user = User::where('email', $request->login)
            ->orWhere('username', $request->login)
            ->first();

        if (! $user || ! Hash::check($request->password, $user->password)) {
            throw ValidationException::withMessages([
                'login' => ['Email/username atau password salah.'],
            ]);
        }

        $token = $user->createToken('mobile')->plainTextToken;

        return response()->json([
            'user'  => $user,
            'token' => $token,
            'iot'   => IotConfigService::clientPayload($request),
        ]);
    }

    public function forgotPassword(Request $request)
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
        ]);

        $email = strtolower(trim($data['email']));
        $user = User::where('email', $email)->first();

        if (! $user) {
            throw ValidationException::withMessages([
                'email' => ['Email tidak terdaftar pada sistem.'],
            ]);
        }

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        DB::table('password_reset_tokens')->updateOrInsert(
            ['email' => $email],
            [
                'token'      => Hash::make($code),
                'created_at' => now(),
            ]
        );

        Log::info("[SmartCabinet] Kode reset password untuk {$email}: {$code}");

        $payload = [
            'message' => 'Kode reset 6 digit telah dikirim.',
        ];

        // Sertakan kode OTP langsung di respons aplikasi selama server belum dihubungkan ke SMTP eksternal nyata
        // (misal MAIL_MAILER=log di localhost maupun di VM Docker), sehingga di APK tetap muncul tombol isi otomatis!
        $mailer = strtolower((string) config('mail.default', 'log'));
        $noExternalSmtp = in_array($mailer, ['log', 'array', 'null', ''], true);
        if (config('app.debug') || $noExternalSmtp || (bool) env('SHOW_DEMO_OTP', true)) {
            $payload['debug_code'] = $code;
        }

        return response()->json($payload);
    }

    public function verifyResetCode(Request $request)
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'code'  => ['required', 'digits:6'],
        ]);

        $email = strtolower(trim($data['email']));
        $row = DB::table('password_reset_tokens')->where('email', $email)->first();

        if (! $row || ! $row->created_at || Carbon::parse($row->created_at)->addMinutes(15)->isPast()) {
            throw ValidationException::withMessages([
                'code' => ['Kode sudah kedaluwarsa. Silakan kirim ulang kode.'],
            ]);
        }

        if (! Hash::check($data['code'], $row->token)) {
            throw ValidationException::withMessages([
                'code' => ['Kode verifikasi 6 digit tidak sesuai.'],
            ]);
        }

        return response()->json(['valid' => true]);
    }

    public function resetPassword(Request $request)
    {
        $data = $request->validate([
            'email'    => ['required', 'email'],
            'code'     => ['required', 'digits:6'],
            'password' => ['required', Password::min(8)->numbers()->symbols()],
        ]);

        $email = strtolower(trim($data['email']));
        $row = DB::table('password_reset_tokens')->where('email', $email)->first();

        if (! $row || ! $row->created_at || Carbon::parse($row->created_at)->addMinutes(15)->isPast() || ! Hash::check($data['code'], $row->token)) {
            throw ValidationException::withMessages([
                'code' => ['Kode reset tidak sah atau sudah kedaluwarsa.'],
            ]);
        }

        $user = User::where('email', $email)->firstOrFail();
        $user->password = $data['password'];
        $user->save();

        DB::table('password_reset_tokens')->where('email', $email)->delete();

        return response()->json(['message' => 'Kata sandi berhasil diperbarui.']);
    }

    public function me(Request $request)
    {
        return response()->json([
            'user' => $request->user(),
            'iot'  => IotConfigService::clientPayload($request),
        ]);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => 'Berhasil keluar.']);
    }
}
