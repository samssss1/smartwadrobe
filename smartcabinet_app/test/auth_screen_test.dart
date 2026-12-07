import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartcabinet_app/core/theme.dart';
import 'package:smartcabinet_app/providers/auth_provider.dart';
import 'package:smartcabinet_app/screens/auth_screen.dart';
import 'package:smartcabinet_app/services/biometric_auth_service.dart';
import 'package:smartcabinet_app/widgets/app_toast.dart';
import 'package:smartcabinet_app/widgets/biometric_auth_sheet.dart';

void main() {
  testWidgets('AuthScreen UI renders login and switch to register', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
        ],
        child: const MaterialApp(
          home: AuthScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Pastikan tombol atau judul masuk tersedia
    expect(find.text('Masuk'), findsWidgets);

    // Cari tab / tombol daftar untuk berpindah ke mode Sign Up
    final daftarFinder = find.text('Daftar');
    if (daftarFinder.evaluate().isNotEmpty) {
      await tester.tap(daftarFinder.first);
      await tester.pumpAndSettle();
      // Pastikan form registrasi terbuka (seperti kolom Nama Lengkap)
      expect(find.byType(TextFormField), findsWidgets);
    }
  });

  testWidgets('AppToast renders non-intrusive top capsule and auto-dismisses', (tester) async {
    int bottomClicks = 0;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: appNavigatorKey,
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () {
                    AppToast.success(
                      ctx,
                      'Paket Max Diaktifkan',
                      subtitle: 'Keluarga • 12 bln — Rp504.000',
                    );
                  },
                  child: const Text('Trigger Toast'),
                ),
                ElevatedButton(
                  onPressed: () => bottomClicks++,
                  child: const Text('Bottom Action'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger Toast'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Paket Max Diaktifkan'), findsOneWidget);
    expect(find.text('Keluarga • 12 bln — Rp504.000'), findsOneWidget);

    // Pastikan tombol di bawah tetap bisa diklik tanpa terhalang toast
    await tester.tap(find.text('Bottom Action'));
    expect(bottomClicks, 1);

    // Pastikan otomatis menghilang setelah durasi selesai
    await tester.pump(const Duration(milliseconds: 3200));
    await tester.pumpAndSettle();
    expect(find.text('Paket Max Diaktifkan'), findsNothing);
  });

  test('BiometricAuthService chooses Fingerprint on Android with sensor and Face ID when absent or on iOS', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.smartcabinet.app/biometrics');
    bool mockHasFingerprint = true;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'checkBiometricCapability') {
        return <String, dynamic>{'hasFingerprint': mockHasFingerprint};
      }
      return null;
    });

    try {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      mockHasFingerprint = true;
      expect(await BiometricAuthService.detectKind(), BiometricKind.fingerprint);

      mockHasFingerprint = false;
      expect(await BiometricAuthService.detectKind(), BiometricKind.faceId);

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(await BiometricAuthService.detectKind(), BiometricKind.faceId);
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('BiometricAuthSheet transitions cleanly to iOS Face ID and verifies', (tester) async {
    bool? verifiedResult;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                verifiedResult = await BiometricAuthSheet.show(
                  ctx,
                  initialKind: BiometricKind.fingerprint,
                  accountLabel: 'Badrus (@samsii)',
                  fastTestMode: true,
                );
              },
              child: const Text('Start Biometric'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Start Biometric'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Verifikasi Sidik Jari'), findsOneWidget);

    // Beralih ke Face ID ala iOS
    await tester.tap(find.text('Tanpa sidik jari? Pakai Face ID'));
    await tester.pump();
    expect(find.text('Face ID'), findsOneWidget);

    // Tunggu pemindaian cepat selesai dan dialog tertutup dengan nilai true
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(verifiedResult, isTrue);
  });
}
