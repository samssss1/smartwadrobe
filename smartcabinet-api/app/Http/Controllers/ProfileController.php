<?php

namespace App\Http\Controllers;

use App\Services\IotConfigService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class ProfileController extends Controller
{
    public function show(Request $request)
    {
        return response()->json([
            'user' => $request->user()->fresh(),
            'iot'  => IotConfigService::clientPayload($request),
        ]);
    }

    public function update(Request $request)
    {
        $user = $request->user();

        $data = $request->validate([
            'name'     => ['required', 'string', 'max:100'],
            'username' => [
                'required', 'string', 'min:3', 'max:30', 'alpha_dash',
                Rule::unique('users', 'username')->ignore($user->id),
            ],
        ]);

        $user->update($data);

        return response()->json(['user' => $user->fresh()]);
    }

    /** Upload / ganti foto profil (multipart, field "photo"). */
    public function uploadPhoto(Request $request)
    {
        $request->validate([
            'photo' => ['required', 'image', 'max:5120'], // maks 5 MB
        ]);

        $user = $request->user();
        $request->file('photo')->storeAs('avatars', (string) $user->id, 'public');

        return response()->json(['user' => $user->fresh()]);
    }

    public function deletePhoto(Request $request)
    {
        $user = $request->user();
        Storage::disk('public')->delete('avatars/' . $user->id);

        return response()->json(['user' => $user->fresh()]);
    }

    /** Menampilkan foto (publik, supaya Image.network bisa memuatnya). */
    public function avatar(int $id)
    {
        $path = 'avatars/' . $id;
        abort_unless(Storage::disk('public')->exists($path), 404);

        return response()->file(
            Storage::disk('public')->path($path),
            ['Cache-Control' => 'public, max-age=86400']
        );
    }
}
