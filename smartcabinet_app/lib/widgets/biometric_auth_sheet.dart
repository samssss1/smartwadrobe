import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/biometric_auth_service.dart';

/// Dialog/HUD autentikasi biometrik adaptif:
/// 1. `BiometricKind.fingerprint`: Pemindai Sidik Jari Ultrasonik Android (dengan opsi 1-ketuk
///    beralih ke Face ID bila perangkat tidak memiliki sensor sidik jari).
/// 2. `BiometricKind.faceId`: Pemindai Face ID ikonik bergaya Apple iOS Dynamic Island / Liquid Glass.
class BiometricAuthSheet extends StatefulWidget {
  final BiometricKind initialKind;
  final String accountLabel;
  final bool fastTestMode;
  final ValueChanged<BiometricKind>? onKindChanged;

  const BiometricAuthSheet({
    super.key,
    required this.initialKind,
    required this.accountLabel,
    this.fastTestMode = false,
    this.onKindChanged,
  });

  static Future<bool> show(
    BuildContext context, {
    required BiometricKind initialKind,
    required String accountLabel,
    bool fastTestMode = false,
    ValueChanged<BiometricKind>? onKindChanged,
  }) async {
    final ok = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Biometric',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: Duration(milliseconds: fastTestMode ? 60 : 240),
      pageBuilder: (ctx, anim, secAnim) => BiometricAuthSheet(
        initialKind: initialKind,
        accountLabel: accountLabel,
        fastTestMode: fastTestMode,
        onKindChanged: onKindChanged,
      ),
      transitionBuilder: (ctx, anim, secAnim, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
    return ok == true;
  }

  @override
  State<BiometricAuthSheet> createState() => _BiometricAuthSheetState();
}

enum _ScanPhase { idle, scanning, verified }

class _BiometricAuthSheetState extends State<BiometricAuthSheet>
    with TickerProviderStateMixin {
  late BiometricKind _kind = widget.initialKind;
  _ScanPhase _phase = _ScanPhase.idle;

  late final AnimationController _scanLoopCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  late final AnimationController _holdProgressCtrl = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.fastTestMode ? 120 : 620),
  );

  Timer? _autoFaceTimer;
  Timer? _finishTimer;

  @override
  void initState() {
    super.initState();
    _holdProgressCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && _phase != _ScanPhase.verified) {
        _markVerified();
      }
    });

    if (_kind == BiometricKind.faceId) {
      _startFaceIdScan();
    } else {
      _scanLoopCtrl.repeat(reverse: true);
    }
  }

  void _startFaceIdScan() {
    _autoFaceTimer?.cancel();
    setState(() => _phase = _ScanPhase.scanning);
    if (!widget.fastTestMode) {
      _scanLoopCtrl.repeat(reverse: true);
    }
    HapticFeedback.selectionClick();
    _autoFaceTimer = Timer(
      Duration(milliseconds: widget.fastTestMode ? 140 : 1180),
      () {
        if (mounted && _kind == BiometricKind.faceId) {
          _markVerified();
        }
      },
    );
  }

  void _switchKind(BiometricKind next) {
    if (_phase == _ScanPhase.verified || _kind == next) return;
    _autoFaceTimer?.cancel();
    _holdProgressCtrl.reset();
    HapticFeedback.selectionClick();
    BiometricAuthService.savePreferredKind(next);
    widget.onKindChanged?.call(next);
    setState(() {
      _kind = next;
      _phase = _ScanPhase.idle;
    });
    if (next == BiometricKind.faceId) {
      _startFaceIdScan();
    } else {
      _scanLoopCtrl.repeat(reverse: true);
    }
  }

  void _triggerFingerprintTapOrHold() {
    if (_phase == _ScanPhase.verified) return;
    HapticFeedback.lightImpact();
    setState(() => _phase = _ScanPhase.scanning);
    _holdProgressCtrl.forward(from: 0);
  }

  void _markVerified() {
    if (_phase == _ScanPhase.verified || !mounted) return;
    _autoFaceTimer?.cancel();
    _scanLoopCtrl.stop();
    HapticFeedback.mediumImpact();
    setState(() => _phase = _ScanPhase.verified);
    _finishTimer = Timer(
      Duration(milliseconds: widget.fastTestMode ? 80 : 420),
      () {
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      },
    );
  }

  @override
  void dispose() {
    _autoFaceTimer?.cancel();
    _finishTimer?.cancel();
    _scanLoopCtrl.dispose();
    _holdProgressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final isFace = _kind == BiometricKind.faceId;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 332),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Material(
              type: MaterialType.transparency,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF141E33).withValues(alpha: 0.88),
                          const Color(0xFF0A101E).withValues(alpha: 0.82),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.42),
                          blurRadius: 32,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                      child: isFace
                          ? _buildIosFaceIdContent(s)
                          : _buildAndroidFingerprintContent(s),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Tampilan Face ID bergaya Apple iOS Dynamic Island / HUD
  Widget _buildIosFaceIdContent(S s) {
    final verified = _phase == _ScanPhase.verified;
    const iosGreen = Color(0xFF34C759);
    const iosCyan = Color(0xFF38BDF8);
    final activeColor = verified ? iosGreen : iosCyan;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Kapsul status kecil ala Dynamic Island
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_person_rounded,
                size: 12.5,
                color: activeColor,
              ),
              const SizedBox(width: 5),
              Text(
                'Face ID',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontFamilyFallback: AppTypography.fallback,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.15,
                  color: Colors.white.withValues(alpha: 0.90),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Bingkai pemindai Face ID iOS
        SizedBox(
          width: 108,
          height: 108,
          child: AnimatedBuilder(
            animation: _scanLoopCtrl,
            builder: (context, _) {
              return CustomPaint(
                painter: _IosFaceIdGlyphPainter(
                  scanValue: _scanLoopCtrl.value,
                  verified: verified,
                  color: activeColor,
                ),
                child: verified
                    ? Center(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.5, end: 1.0),
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutBack,
                          builder: (context, val, child) =>
                              Transform.scale(scale: val, child: child),
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: iosGreen.withValues(alpha: 0.18),
                              border: Border.all(color: iosGreen, width: 2.2),
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: iosGreen,
                              size: 32,
                            ),
                          ),
                        ),
                      )
                    : null,
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        Text(
          verified
              ? s.t('Face ID Terverifikasi', 'Face ID Verified')
              : s.t('Memindai Wajah…', 'Scanning Face…'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontFamilyFallback: AppTypography.fallback,
            fontSize: 16.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.accountLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontFamilyFallback: AppTypography.fallback,
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: verified
                  ? null
                  : () => Navigator.of(context).pop(false),
              child: Text(
                s.t('Batal', 'Cancel'),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Tampilan Pemindai Sidik Jari Ultrasonik Android + Opsi Beralih ke Face ID
  Widget _buildAndroidFingerprintContent(S s) {
    final verified = _phase == _ScanPhase.verified;
    const emerald = Color(0xFF10B981);
    const cyan = Color(0xFF22D3EE);
    final accent = verified ? emerald : cyan;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          verified
              ? s.t('Sidik Jari Cocok', 'Fingerprint Verified')
              : s.t('Verifikasi Sidik Jari', 'Fingerprint Verification'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontFamilyFallback: AppTypography.fallback,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.accountLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontFamilyFallback: AppTypography.fallback,
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 22),

        // Pad sensor sidik jari interaktif
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _triggerFingerprintTapOrHold,
          onLongPressStart: (_) => _triggerFingerprintTapOrHold(),
          child: AnimatedBuilder(
            animation: Listenable.merge([_scanLoopCtrl, _holdProgressCtrl]),
            builder: (context, _) {
              final pulse = 1.0 + (_scanLoopCtrl.value * 0.06);
              final progress = verified ? 1.0 : _holdProgressCtrl.value;

              return SizedBox(
                width: 108,
                height: 108,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Gelombang ultrasonik luar
                    Transform.scale(
                      scale: pulse,
                      child: Container(
                        width: 98,
                        height: 98,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.09),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.24),
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    // Cincin progres pemindaian
                    SizedBox(
                      width: 84,
                      height: 84,
                      child: CircularProgressIndicator(
                        value: progress > 0 ? progress : null,
                        strokeWidth: 2.8,
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          progress > 0
                              ? accent
                              : accent.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    // Inti tombol sidik jari
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.16),
                      ),
                      child: Icon(
                        verified
                            ? Icons.check_rounded
                            : Icons.fingerprint_rounded,
                        size: 40,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Text(
          verified
              ? s.t('Masuk ke Smart Wardrobe…', 'Signing in…')
              : s.t(
                  'Sentuh ikon sidik jari untuk verifikasi',
                  'Touch the fingerprint sensor to verify',
                ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 14),

        // Opsi otomatis ke Face ID iOS bila HP tidak memiliki sensor sidik jari
        InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: verified ? null : () => _switchKind(BiometricKind.faceId),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.center_focus_weak_rounded,
                  size: 15,
                  color: Color(0xFF38BDF8),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    s.t(
                      'Tanpa sidik jari? Pakai Face ID',
                      'No fingerprint? Use Face ID',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed:
              verified ? null : () => Navigator.of(context).pop(false),
          child: Text(
            s.t('Batal', 'Cancel'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

/// Melukis ikon & bingkai sudut lengkung khas Apple iOS Face ID
/// beserta garis pindai halus saat memverifikasi wajah.
class _IosFaceIdGlyphPainter extends CustomPainter {
  final double scanValue;
  final bool verified;
  final Color color;

  const _IosFaceIdGlyphPainter({
    required this.scanValue,
    required this.verified,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bracketPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;

    const pad = 6.0;
    const arm = 22.0;
    const r = 16.0;

    // 4 sudut lengkung khas iOS Face ID
    final corners = Path()
      // Kiri atas
      ..moveTo(pad, pad + arm)
      ..lineTo(pad, pad + r)
      ..arcToPoint(
        const Offset(pad + r, pad),
        radius: const Radius.circular(r),
      )
      ..lineTo(pad + arm, pad)
      // Kanan atas
      ..moveTo(w - pad - arm, pad)
      ..lineTo(w - pad - r, pad)
      ..arcToPoint(
        Offset(w - pad, pad + r),
        radius: const Radius.circular(r),
      )
      ..lineTo(w - pad, pad + arm)
      // Kanan bawah
      ..moveTo(w - pad, h - pad - arm)
      ..lineTo(w - pad, h - pad - r)
      ..arcToPoint(
        Offset(w - pad - r, h - pad),
        radius: const Radius.circular(r),
      )
      ..lineTo(w - pad - arm, h - pad)
      // Kiri bawah
      ..moveTo(pad + arm, h - pad)
      ..lineTo(pad + r, h - pad)
      ..arcToPoint(
        Offset(pad, h - pad - r),
        radius: const Radius.circular(r),
      )
      ..lineTo(pad, h - pad - arm);

    canvas.drawPath(corners, bracketPaint);

    if (verified) return;

    // Kontur wajah ikonik Apple Face ID (mata, hidung J, senyum lembut)
    final facePaint = Paint()
      ..color = color.withValues(alpha: 0.90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    // Mata kiri & kanan
    canvas.drawLine(
      Offset(w * 0.35, h * 0.36),
      Offset(w * 0.35, h * 0.44),
      facePaint,
    );
    canvas.drawLine(
      Offset(w * 0.65, h * 0.36),
      Offset(w * 0.65, h * 0.44),
      facePaint,
    );

    // Hidung bentuk J
    final nose = Path()
      ..moveTo(w * 0.50, h * 0.37)
      ..lineTo(w * 0.50, h * 0.53)
      ..arcToPoint(
        Offset(w * 0.45, h * 0.56),
        radius: const Radius.circular(5),
      );
    canvas.drawPath(nose, facePaint);

    // Senyum lengkung
    final smileRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.60),
      width: w * 0.30,
      height: h * 0.18,
    );
    canvas.drawArc(smileRect, 0.18 * math.pi, 0.64 * math.pi, false, facePaint);

    // Garis pindai laser halus bergerak naik-turun di dalam bingkai Face ID
    final scanY = pad + 10 + (h - (pad + 10) * 2) * scanValue;
    final scanRect = Rect.fromLTWH(pad + 6, scanY - 10, w - (pad + 6) * 2, 20);
    canvas.drawRect(
      scanRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.0),
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(scanRect),
    );
    canvas.drawLine(
      Offset(pad + 8, scanY),
      Offset(w - pad - 8, scanY),
      Paint()
        ..color = color.withValues(alpha: 0.75)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _IosFaceIdGlyphPainter oldDelegate) =>
      oldDelegate.scanValue != scanValue ||
      oldDelegate.verified != verified ||
      oldDelegate.color != color;
}
