import 'package:flutter/material.dart';

/// Konstanta tipografi bergaya antarmuka iPhone terbaru (SF Pro / Apple HIG metrics).
class AppTypography {
  static const String fontFamily = 'AppleUI';
  static const List<String> fallback = [
    '.SF Pro Text',
    '.SF Pro Display',
    '.SF UI Text',
    '-apple-system',
    'BlinkMacSystemFont',
    'Helvetica Neue',
  ];
}

/// Konstanta statis bawaan (tetap dipertahankan agar kompatibel dengan kode/tes lama).
class AppColors {
  static const cyan = Color(0xFF22D3EE);
  static const cyanDark = Color(0xFF0E7490);
  static const green = Color(0xFF34D399);
  static const bg = Color(0xFFF1F5F9);
  static const bgDark = Color(0xFF0B0F1A);
  static const cardDark = Color(0xFF131A2B);
  static const text = Color(0xFF0F172A);
  static const textDark = Color(0xFFF1F5F9);
  static const muted = Color(0xFF64748B);
  static const mutedDark = Color(0xFF94A3B8);
  static const border = Color(0xFFE2E8F0);
  static const danger = Color(0xFFF43F5E);
  static const amber = Color(0xFFFBBF24);
  static const gradient = LinearGradient(
    colors: [cyan, green],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

/// Palet dinamis sesuai sistem desain Smart Wardrobe (Dark & Light).
class AppPalette {
  final bool isDark;
  final Color bg;
  final Color card;
  final Color inputBg;
  final Color track;
  final Color border;
  final Color text;
  final Color muted;
  final Color subtle;
  final Color cyan;
  final Color accentText;
  final Color onCyan;
  final Color green;
  final Color amber;
  final Color danger;

  const AppPalette({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.inputBg,
    required this.track,
    required this.border,
    required this.text,
    required this.muted,
    required this.subtle,
    required this.cyan,
    required this.accentText,
    required this.onCyan,
    required this.green,
    required this.amber,
    required this.danger,
  });

  static const dark = AppPalette(
    isDark: true,
    bg: Color(0xFF0B0F1A),
    card: Color(0xFF131A2B),
    inputBg: Color(0xFF0B0F1A),
    track: Color(0xFF243049),
    border: Color(0x14FFFFFF),
    text: Color(0xFFF1F5F9),
    muted: Color(0xFF94A3B8),
    subtle: Color(0xFFA6B0BF),
    cyan: Color(0xFF22D3EE),
    accentText: Color(0xFF22D3EE),
    onCyan: Color(0xFF0B0F1A),
    green: Color(0xFF34D399),
    amber: Color(0xFFFBBF24),
    danger: Color(0xFFF43F5E),
  );

  static const light = AppPalette(
    isDark: false,
    bg: Color(0xFFF2F2F7), // warna latar iOS System Grouped Background
    card: Color(0xFFFFFFFF),
    inputBg: Color(0xFFF2F2F7),
    track: Color(0xFFE5E5EA),
    border: Color(0x180F172A),
    text: Color(0xFF111827),
    muted: Color(0xFF636366),
    subtle: Color(0xFF8E8E93),
    cyan: Color(0xFF22D3EE),
    accentText: Color(0xFF0E7490),
    onCyan: Color(0xFF0B0F1A),
    green: Color(0xFF10B981),
    amber: Color(0xFFD97706),
    danger: Color(0xFFE11D48),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => AppPalette.of(this);
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

ThemeData buildTheme([Brightness brightness = Brightness.light]) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;

  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );

  TextStyle iosStyle({
    required double size,
    required FontWeight weight,
    required Color color,
    required double tracking,
  }) =>
      TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontFamilyFallback: AppTypography.fallback,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: tracking,
        color: color,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppTypography.fontFamily,
    fontFamilyFallback: AppTypography.fallback,
    scaffoldBackgroundColor: p.bg,
    cardColor: p.card,
    dividerColor: p.border,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.cyan,
      brightness: brightness,
      surface: p.card,
    ).copyWith(
      primary: p.cyan,
      onPrimary: p.onCyan,
      error: p.danger,
      onSurface: p.text,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.text,
      elevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: iosStyle(
        size: 17,
        weight: FontWeight.w600,
        color: p.text,
        tracking: -0.41,
      ),
    ),
    textTheme: TextTheme(
      headlineLarge: iosStyle(
        size: 32,
        weight: FontWeight.w700,
        color: p.text,
        tracking: -0.50,
      ),
      headlineMedium: iosStyle(
        size: 26,
        weight: FontWeight.w700,
        color: p.text,
        tracking: -0.42,
      ),
      titleLarge: iosStyle(
        size: 20,
        weight: FontWeight.w600,
        color: p.text,
        tracking: -0.38,
      ),
      titleMedium: iosStyle(
        size: 16,
        weight: FontWeight.w600,
        color: p.text,
        tracking: -0.32,
      ),
      bodyLarge: iosStyle(
        size: 16,
        weight: FontWeight.w400,
        color: p.text,
        tracking: -0.31,
      ),
      bodyMedium: iosStyle(
        size: 14,
        weight: FontWeight.w400,
        color: p.text,
        tracking: -0.22,
      ),
      bodySmall: iosStyle(
        size: 12,
        weight: FontWeight.w400,
        color: p.muted,
        tracking: -0.08,
      ),
      labelLarge: iosStyle(
        size: 14,
        weight: FontWeight.w600,
        color: p.text,
        tracking: -0.24,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor:
          p.isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
      contentTextStyle: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontFamilyFallback: AppTypography.fallback,
        color: Colors.white,
        fontSize: 13.5,
        letterSpacing: -0.2,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.inputBg,
      hintStyle: iosStyle(
        size: 13.5,
        weight: FontWeight.w400,
        color: p.muted,
        tracking: -0.2,
      ),
      prefixIconColor: p.muted,
      suffixIconColor: p.muted,
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
      border: border(p.border),
      enabledBorder: border(p.border),
      focusedBorder: border(p.cyan, 1.5),
      errorBorder: border(p.danger),
      focusedErrorBorder: border(p.danger, 1.5),
    ),
  );
}
