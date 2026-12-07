import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n.dart';
import '../widgets/biometric_auth_sheet.dart';
import 'biometric_web_stub.dart'
    if (dart.library.js_interop) 'biometric_web_impl.dart' as web_bio;

enum BiometricKind { fingerprint, faceId }

class BiometricAuthService {
  static const MethodChannel _channel =
      MethodChannel('com.smartcabinet.app/biometrics');
  static const String _prefKey = 'pref_biometric_kind';

  /// Menentukan metode biometrik utama perangkat:
  /// - Android Native (APK): cek hardware sensor sidik jari; jika ada -> Fingerprint,
  ///   jika HP tidak memiliki sensor sidik jari -> otomatis beralih ke Face ID ala iOS.
  /// - iOS (iPhone): otomatis Face ID.
  /// - Web Browser: menghormati pilihan tersimpan, di Android memakai Fingerprint (kecuali
  ///   WebAuthn mendeteksi tidak ada biometrik maka otomatis Face ID), di iOS/lainnya Face ID.
  static Future<BiometricKind> detectKind() async {
    try {
      // 1. Android Native APK -> deteksi langsung sensor hardware sidik jari
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final map = await _channel
            .invokeMapMethod<String, dynamic>('checkBiometricCapability');
        final hasFp = map?['hasFingerprint'] == true;
        return hasFp ? BiometricKind.fingerprint : BiometricKind.faceId;
      }

      // 2. iOS (Native maupun Safari/Browser di iPhone) -> selalu Face ID
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return BiometricKind.faceId;
      }

      // 3. Web Browser (Android / Laptop)
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'faceId') return BiometricKind.faceId;
      if (saved == 'fingerprint') return BiometricKind.fingerprint;

      if (kIsWeb) {
        final webAvailable = await web_bio.checkWebPlatformBiometrics();
        if (defaultTargetPlatform == TargetPlatform.android) {
          // Jika browser di konteks aman melaporkan HP Android tidak punya biometrik -> Face ID
          if (webAvailable == false) return BiometricKind.faceId;
          return BiometricKind.fingerprint;
        }
        // Di perangkat non-Android tanpa fingerprint -> Face ID ala iOS
        return BiometricKind.faceId;
      }
    } catch (_) {}

    return defaultTargetPlatform == TargetPlatform.android
        ? BiometricKind.fingerprint
        : BiometricKind.faceId;
  }

  static Future<void> savePreferredKind(BiometricKind kind) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKey,
        kind == BiometricKind.faceId ? 'faceId' : 'fingerprint',
      );
    } catch (_) {}
  }

  /// Menjalankan verifikasi biometrik sebelum masuk cepat:
  /// Mengembalikan `true` jika terverifikasi, `false` jika dibatalkan.
  static Future<bool> authenticate(
    BuildContext context, {
    required String accountLabel,
  }) async {
    final s = S.read(context);
    // Dalam lingkungan flutter_test (AutomatedTestWidgetsFlutterBinding), hindari jeda kamera/native
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('TestWidgetsFlutterBinding')) {
      final testKind = await detectKind();
      if (!context.mounted) return false;
      return BiometricAuthSheet.show(
        context,
        initialKind: testKind,
        accountLabel: accountLabel,
        fastTestMode: true,
      );
    }

    final kind = await detectKind();
    if (!context.mounted) return false;

    // Di Android Native (APK) dengan sensor sidik jari aktif -> panggil OS BiometricPrompt asli!
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        kind == BiometricKind.fingerprint) {
      try {
        final res = await _channel.invokeMethod<String>(
          'authenticateFingerprint',
          <String, dynamic>{
            'title': s.t('Masuk Cepat Smart Wardrobe', 'Smart Wardrobe Quick Sign-In'),
            'subtitle': accountLabel,
            'fallbackLabel': s.t('Gunakan Face ID', 'Use Face ID'),
          },
        );
        if (res == 'authenticated') {
          HapticFeedback.mediumImpact();
          return true;
        }
        if (res == 'use_face_id') {
          if (!context.mounted) return false;
          return await BiometricAuthSheet.show(
            context,
            initialKind: BiometricKind.faceId,
            accountLabel: accountLabel,
          );
        }
        return false;
      } catch (_) {
        if (!context.mounted) return false;
        return BiometricAuthSheet.show(
          context,
          initialKind: BiometricKind.faceId,
          accountLabel: accountLabel,
        );
      }
    }

    return BiometricAuthSheet.show(
      context,
      initialKind: kind,
      accountLabel: accountLabel,
    );
  }
}
