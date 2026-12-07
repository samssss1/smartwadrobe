import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../screens/subscription_screen.dart';
import 'gradient_button.dart';

bool isProLocked(BuildContext context) {
  if (!AppConfig.enforceProLock) return false;
  return !(context.watch<AuthProvider>().user?.hasFullProFeatures ?? false);
}

class ProLock extends StatelessWidget {
  final Widget child;
  final bool locked;
  final String message;
  final VoidCallback? onUpgrade;

  const ProLock({
    super.key,
    required this.child,
    required this.locked,
    this.message = 'Berlangganan Pro untuk membuka fitur ini.',
    this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    if (!locked) return child;
    final p = context.palette;
    final s = S.of(context);

    return Stack(
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
          child: IgnorePointer(child: child),
        ),
        Positioned.fill(
          child: Container(
            color: p.bg.withValues(alpha: 0.68),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 320),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: p.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: p.cyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.cyan.withValues(alpha: 0.4)),
                    ),
                    child: Icon(Icons.lock_rounded, color: p.cyan, size: 30),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.proFeatureTitle,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, fontSize: 13.5),
                  ),
                  const SizedBox(height: 18),
                  GradientButton(
                    label: s.upgradePlan,
                    height: 48,
                    onPressed: onUpgrade ??
                        () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const SubscriptionScreen(),
                            )),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
