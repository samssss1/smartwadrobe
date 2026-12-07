import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../providers/preferences_provider.dart';

/// Bottom sheet pemilih Bahasa (ID / EN) sesuai layar Figma `09 · Language sheet`.
Future<void> showLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    isScrollControlled: true,
    builder: (_) => const _LanguageSheet(),
  );
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context) {
    final prefs = Provider.of<PreferencesProvider?>(context);
    final currentLang = prefs?.lang ?? 'id';
    final s = S.of(context);
    final p = context.palette;

    Widget option({
      required String code,
      required String badge,
      required String title,
      required String subtitle,
    }) {
      final selected = currentLang == code;
      return InkWell(
        onTap: () async {
          await prefs?.setLang(code);
          if (context.mounted) Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 64,
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          decoration: BoxDecoration(
            color: selected
                ? p.cyan.withValues(alpha: 0.08)
                : p.inputBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? p.cyan.withValues(alpha: 0.9) : p.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? p.cyan.withValues(alpha: 0.16)
                      : p.muted.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? p.accentText : p.muted,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selected ? s.activeLanguage : subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? p.cyan : p.muted.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: p.border),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.muted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.language,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.chooseAppLanguage,
                  style: TextStyle(fontSize: 14, color: p.muted),
                ),
                const SizedBox(height: 16),
                option(
                  code: 'id',
                  badge: 'ID',
                  title: 'Bahasa Indonesia',
                  subtitle: s.indonesianSubtitle,
                ),
                const SizedBox(height: 12),
                option(
                  code: 'en',
                  badge: 'EN',
                  title: 'English',
                  subtitle: s.englishSubtitle,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      s.cancel,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: p.muted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol chip bahasa (🌐 ID ▾) di pojok kanan atas layar Auth sesuai Figma.
class LanguageChipButton extends StatelessWidget {
  const LanguageChipButton({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = Provider.of<PreferencesProvider?>(context);
    final langCode = (prefs?.lang ?? 'id').toUpperCase();
    final p = context.palette;

    return Material(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showLanguageSheet(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.language_rounded, size: 16, color: p.muted),
              const SizedBox(width: 6),
              Text(
                langCode,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol ganti tema Gelap / Terang langsung di halaman Login & Lupa Sandi.
class ThemeChipButton extends StatelessWidget {
  const ThemeChipButton({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = Provider.of<PreferencesProvider?>(context);
    final p = context.palette;
    final s = S.of(context);
    final isDark = p.isDark;

    return Semantics(
      button: true,
      label: '${s.appearance}: ${isDark ? s.dark : s.light}',
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            final next = isDark ? AppAppearance.light : AppAppearance.dark;
            prefs?.setAppearance(next);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  size: 16,
                  color: isDark ? p.cyan : p.amber,
                ),
                const SizedBox(width: 6),
                Text(
                  isDark ? s.dark : s.light,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
