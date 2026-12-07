import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/preferences_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'widgets/app_toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
  await AppConfig.load();
  final prefs = PreferencesProvider();
  await prefs.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: prefs),
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProvider(
          create: (ctx) => DashboardProvider(ctx.read<AuthProvider>()),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Smart Wardrobe',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: prefs.themeMode,
      builder: (context, child) => _MobileAppFrame(child: child!),
      home: const AuthGate(),
    );
  }
}

/// Memastikan aplikasi selalu tampil dalam proporsi layar Smartphone murni:
/// - Di HP asli (lebar <= 500px): tampil penuh 100% native edge-to-edge.
/// - Saat dipratinjau di layar lebar laptop: dikunci ke kanvas ukuran HP (412px)
///   agar seluruh navigasi bawah, bottom sheet, & kartu tidak pernah melebar seperti web.
class _MobileAppFrame extends StatelessWidget {
  final Widget child;
  const _MobileAppFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= 500) {
      return child;
    }

    const phoneWidth = 412.0;
    final maxPhoneHeight = mq.size.height >= 860 ? 880.0 : mq.size.height;
    final hasVerticalMargin = mq.size.height > maxPhoneHeight;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final constrainedMq = mq.copyWith(
      size: Size(phoneWidth, maxPhoneHeight),
    );

    return ColoredBox(
      color: isDark ? const Color(0xFF050811) : const Color(0xFFCBD5E1),
      child: Center(
        child: Container(
          width: phoneWidth,
          height: maxPhoneHeight,
          decoration: BoxDecoration(
            borderRadius:
                hasVerticalMargin ? BorderRadius.circular(36) : BorderRadius.zero,
            border: Border.symmetric(
              vertical: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.10),
              ),
              horizontal: hasVerticalMargin
                  ? BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.10),
                    )
                  : BorderSide.none,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.18),
                blurRadius: 40,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: MediaQuery(
            data: constrainedMq,
            child: child,
          ),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.initializing) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: context.palette.cyan),
        ),
      );
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduceMotion ? 0 : 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final offsetTween = Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetTween.animate(animation),
            child: child,
          ),
        );
      },
      child: auth.isLoggedIn
          ? const HomeShell(key: ValueKey('shell'))
          : const AuthScreen(key: ValueKey('auth')),
    );
  }
}
