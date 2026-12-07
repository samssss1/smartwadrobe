import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/l10n.dart';
import '../core/plan.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/preferences_provider.dart';
import '../services/camera_capture_helper.dart';
import '../widgets/app_toast.dart';
import '../widgets/avatar.dart';
import '../widgets/connection_dialog.dart';
import '../widgets/language_sheet.dart';
import '../widgets/liquid_glass_header.dart';
import 'avatar_crop_screen.dart';
import 'billing_history_screen.dart';
import 'help_screen.dart';
import 'home_shell.dart';
import 'payment_methods_screen.dart';
import 'subscription_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    final prefs = context.watch<PreferencesProvider>();
    final s = S.of(context);
    final p = context.palette;

    final previewAudience =
        PlanCatalog.normalizeAudience(prefs.subscriptionAudience);
    final indProQuote = PlanCatalog.quote(
      tier: user.isPro ? user.planTier : prefs.selectedTier,
      audience: 'individual',
      months: user.isPro ? user.planMonths : prefs.selectedMonths,
    );
    final famProQuote = PlanCatalog.quote(
      tier: user.isPro ? user.planTier : prefs.selectedTier,
      audience: 'family',
      months: user.isPro ? user.planMonths : prefs.selectedMonths,
    );
    final audienceDiffersFromActive =
        user.isPro && user.planAudience != previewAudience;
    final switchPreviewQuote = PlanCatalog.quote(
      tier: user.planTier,
      audience: previewAudience,
      months: user.planMonths,
    );

    return LiquidGlassPageLayout(
      headerBaseHeight: 68.0,
      header: LiquidGlassHeader(
        title: s.navProfile,
        subtitle: '@${user.username}',
        actions: [
          LiquidGlassIconButton(
            icon: Icons.settings_outlined,
            tooltip: s.navSettings,
            onTap: () => HomeShell.selectTab(context, 2),
          ),
        ],
      ),
      builder: (context, topPad) => ListView(
        padding: EdgeInsets.fromLTRB(20, topPad, 20, 124),
        children: [
          // --- User Card (node 230:1146) ---
          _UserIdentityCard(user: user),
              const SizedBox(height: 16),

              // --- Langganan Saya (node 230:1156) ---
              Text(
                s.mySubscription,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 8),
              user.isPro
                  ? _ActiveSubscriptionCard(user: user, prefs: prefs)
                  : _FreeOfferCard(prefs: prefs),
              const SizedBox(height: 16),

              // --- Jenis Langganan (node 230:1191) ---
              Text(
                s.subscriptionType,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _SubscriptionTypeCard(
                      icon: Icons.person_outline_rounded,
                      title: s.individual,
                      subtitle:
                          '${s.oneUser} • ${rupiah(indProQuote.monthlyPrice)}/${s.t('bln', 'mo')}',
                      selected: previewAudience == 'individual',
                      onTap: () => prefs.setSubscriptionAudience('individual'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SubscriptionTypeCard(
                      icon: Icons.home_outlined,
                      title: s.family,
                      subtitle:
                          '${s.upTo6} • ${rupiah(famProQuote.monthlyPrice)}/${s.t('bln', 'mo')}',
                      selected: previewAudience == 'family',
                      onTap: () => prefs.setSubscriptionAudience('family'),
                    ),
                  ),
                ],
              ),
              if (audienceDiffersFromActive) ...[
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: p.cyan.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.cyan.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 18,
                          color: p.accentText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.t(
                              'Beralih ke ${switchPreviewQuote.tierName} ${previewAudience == 'family' ? s.family : s.individual} (${switchPreviewQuote.months} bln • ${rupiah(switchPreviewQuote.totalBill)})',
                              'Switch to ${switchPreviewQuote.tierName} ${previewAudience == 'family' ? s.family : s.individual} (${switchPreviewQuote.months} mo • ${rupiah(switchPreviewQuote.totalBill)})',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.text,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: p.accentText,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // --- Preferensi: Bahasa & Tampilan Gelap/Terang/Otomatis (node 230:1208) ---
              Text(
                s.preferences,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 8),
              _PreferencesCard(prefs: prefs),
              const SizedBox(height: 16),

              // --- Menu Akun (node 230:1240) ---
              _AccountMenuCard(
                onResetDemo: () => _resetDemo(context),
                onLogout: () => _logout(context),
              ),
              const SizedBox(height: 14),

              // --- Versi Aplikasi (tekan lama untuk reset demo) ---
              GestureDetector(
                onLongPress: () => _resetDemo(context),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      'Smart Wardrobe v1.0.0',
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final s = S.read(context);
    final p = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Text(
          s.t('Keluar dari akun?', 'Sign out?'),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
        ),
        content: Text(
          s.t(
            'Anda perlu masuk kembali untuk mengakses kontrol lemari.',
            'You will need to sign in again to access your wardrobe controls.',
          ),
          style: TextStyle(color: p.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel, style: TextStyle(color: p.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              s.signOut,
              style: TextStyle(color: p.danger, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  Future<void> _resetDemo(BuildContext context) async {
    final s = S.read(context);
    final p = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Text(
          s.t('Reset akun demo?', 'Reset demo account?'),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
        ),
        content: Text(
          s.t(
            'Akun dikembalikan ke non-Pro dan riwayat tagihan dihapus. Fitur ini khusus demo.',
            'Reverts account to Free plan and clears billing history (demo only).',
          ),
          style: TextStyle(color: p.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel, style: TextStyle(color: p.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Reset',
              style: TextStyle(color: p.accentText, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.read<AuthProvider>().resetDemo();
    if (!context.mounted) return;
    if (err != null) {
      AppToast.error(context, err);
    } else {
      AppToast.info(
        context,
        s.t('Akun Demo Direset', 'Demo Account Reset'),
        subtitle: s.t(
          'Dikembalikan ke Akun Gratis & tagihan dibersihkan',
          'Reverted to Free plan & billing cleared',
        ),
        icon: Icons.refresh_rounded,
      );
    }
  }
}

class _UserIdentityCard extends StatelessWidget {
  final UserModel user;
  const _UserIdentityCard({required this.user});

  Future<void> _photoSheet(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final s = S.read(context);
    final p = context.palette;

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: p.border),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.muted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: p.text),
              title: Text(
                s.t('Ambil dari kamera', 'Take photo from camera'),
                style: TextStyle(color: p.text, fontWeight: FontWeight.w500),
              ),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: p.text),
              title: Text(
                s.t('Pilih dari galeri', 'Choose from gallery'),
                style: TextStyle(color: p.text, fontWeight: FontWeight.w500),
              ),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            if (user.avatarUrl != null)
              ListTile(
                leading: Icon(Icons.crop_rotate_rounded, color: p.accentText),
                title: Text(
                  s.t('Pangkas & filter foto saat ini', 'Crop & filter current photo'),
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w500),
                ),
                onTap: () => Navigator.pop(ctx, 'recrop'),
              ),
            if (user.avatarUrl != null)
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: p.danger),
                title: Text(
                  s.t('Hapus foto', 'Remove photo'),
                  style: TextStyle(color: p.danger, fontWeight: FontWeight.w500),
                ),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;

    if (choice == 'remove') {
      final err = await auth.removePhoto();
      if (!context.mounted) return;
      if (err != null) {
        AppToast.error(context, err);
      } else {
        AppToast.info(
          context,
          s.t('Foto Profil Dihapus', 'Profile Photo Removed'),
          icon: Icons.person_outline_rounded,
        );
      }
      return;
    }

    try {
      Uint8List? rawBytes;
      if (choice == 'camera') {
        rawBytes = await CameraCaptureHelper.capturePhoto(context);
      } else if (choice == 'recrop' && user.avatarUrl != null) {
        final resp = await http.get(Uri.parse(user.avatarUrl!));
        if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
          rawBytes = resp.bodyBytes;
        }
      } else {
        final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 92,
        );
        if (picked != null) {
          rawBytes = await picked.readAsBytes();
        }
      }

      if (rawBytes == null || !context.mounted) return;

      // Buka editor pangkas bulat & filter warna sebelum mengunggah
      final cropped = await AvatarCropScreen.open(context, rawBytes);
      if (cropped == null || !context.mounted) return;

      final err = await auth.uploadPhoto(cropped, 'avatar.png');
      if (!context.mounted) return;
      if (err != null) {
        AppToast.error(context, err);
      } else {
        AppToast.success(
          context,
          s.t('Foto Profil Diperbarui', 'Profile Photo Updated'),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      AppToast.error(
        context,
        s.t('Tidak Bisa Membuka Foto', 'Could Not Open Image'),
        subtitle: s.t('Silakan pilih gambar lain', 'Please choose another image'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _photoSheet(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Avatar(
                  name: user.name,
                  url: user.avatarUrl,
                  size: 64,
                  radius: 32,
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: p.card,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.border),
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: 12,
                      color: p.accentText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: user.isPro
                            ? p.cyan.withValues(alpha: 0.10)
                            : p.muted.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        user.isPro
                            ? s.t(
                                'Paket ${user.planTierName}',
                                '${user.planTierName} Plan',
                              )
                            : s.freeMember,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: user.isPro ? p.accentText : p.muted,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => _EditProfileDialog(user: user),
                      ),
                      child: Container(
                        height: 26,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: p.border),
                        ),
                        child: Text(
                          s.editProfile,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: p.text,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveSubscriptionCard extends StatelessWidget {
  final UserModel user;
  final PreferencesProvider prefs;

  const _ActiveSubscriptionCard({
    required this.user,
    required this.prefs,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    final start = user.proStartedAt?.toLocal();
    final end = user.proEndsAt?.toLocal();
    final activeQuote = PlanCatalog.quote(
      tier: user.planTier,
      audience: user.planAudience,
      months: user.planMonths,
    );
    final months = activeQuote.months;
    final audienceLabel = activeQuote.isFamily ? s.family : s.individual;
    final paidAmount = user.planPricePaid ?? activeQuote.totalBill;
    final renewalPrice = activeQuote.originalMonthlyPrice;

    var progress = 0.65;
    var daysLeft = 30 * months;
    if (end != null) {
      final cycleStart = start ??
          DateTime(end.year, end.month - months, end.day, end.hour, end.minute);
      final total = end.difference(cycleStart).inSeconds;
      final used = DateTime.now().difference(cycleStart).inSeconds;
      progress = total <= 0 ? 0.65 : (used / total).clamp(0.08, 1.0);
      daysLeft = end.difference(DateTime.now()).inDays.clamp(0, 9999);
    }

    Widget detailRow(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: p.muted)),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: p.text,
                ),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Plan status
          Row(
            children: [
              Icon(Icons.diamond_outlined, size: 20, color: p.cyan),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${activeQuote.tierName} • $audienceLabel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
              ),
              Container(
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: p.green.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: p.green,
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      s.activeBadge,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.green,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Duration summary
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$months ',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                            color: p.text,
                          ),
                        ),
                        TextSpan(
                          text: s.monthsWord,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: p.subtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.subDuration,
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                ],
              ),
              Text(
                s.t('$daysLeft hari tersisa', '$daysLeft days remaining'),
                style: TextStyle(fontSize: 12, color: p.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: p.track,
              valueColor: AlwaysStoppedAnimation(p.cyan),
            ),
          ),
          const SizedBox(height: 10),

          // Billing details
          detailRow(s.startedLabel, start == null ? '-' : dateId(start)),
          detailRow(s.renewsLabel, end == null ? '-' : dateId(end)),
          detailRow(
            s.t('Total dibayar ($months bln)', 'Paid ($months mo)'),
            rupiah(paidAmount),
          ),
          detailRow(
            s.nextPayment,
            '${rupiah(renewalPrice)}/${s.t('bln', 'mo')}',
          ),
          const SizedBox(height: 12),

          // Subscription actions
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SubscriptionScreen(
                          syncFromActivePlanOnOpen: true,
                        ),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.cyan,
                      foregroundColor: p.onCyan,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      s.upgradePlan,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 114,
                height: 34,
                child: OutlinedButton(
                  onPressed: () => _showManageSheet(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.text,
                    side: BorderSide(color: p.border),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    s.manage,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showManageSheet(BuildContext context) {
    final s = S.read(context);
    final p = context.palette;
    final activeQuote = PlanCatalog.quote(
      tier: user.planTier,
      audience: user.planAudience,
      months: user.planMonths,
    );
    final audLabel = activeQuote.isFamily ? s.family : s.individual;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: p.border),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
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
                s.t('Kelola Langganan', 'Manage Subscription'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.t(
                  'Paket ${activeQuote.tierName} ($audLabel • ${activeQuote.months} bln) aktif. Tagihan perpanjangan berikutnya ${rupiah(activeQuote.originalMonthlyPrice)}/bulan.',
                  '${activeQuote.tierName} ($audLabel • ${activeQuote.months} mo) plan is active. Next renewal is ${rupiah(activeQuote.originalMonthlyPrice)}/month.',
                ),
                style: TextStyle(fontSize: 13, color: p.muted),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _cancel(context);
                  },
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text(
                    s.t('Batalkan Langganan', 'Cancel Subscription'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.danger,
                    side: BorderSide(color: p.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _renew(context);
                  },
                  child: Text(
                    s.t(
                      'Demo: simulasikan perpanjangan bulanan',
                      'Demo: simulate monthly renewal',
                    ),
                    style: TextStyle(fontSize: 12.5, color: p.muted),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetCtx),
                  child: Text(
                    s.t('Tutup', 'Close'),
                    style: TextStyle(color: p.text),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _renew(BuildContext context) async {
    final s = S.read(context);
    final err = await context.read<AuthProvider>().simulateRenewal();
    if (!context.mounted) return;
    if (err != null) {
      AppToast.error(context, err);
    } else {
      AppToast.success(
        context,
        s.t('Perpanjangan Disimulasikan', 'Renewal Simulated'),
        subtitle: s.t(
          'Tagihan baru tercatat di Riwayat Pembayaran',
          'New invoice recorded in Billing History',
        ),
        icon: Icons.receipt_long_rounded,
      );
    }
  }

  Future<void> _cancel(BuildContext context) async {
    final s = S.read(context);
    final p = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        title: Text(
          s.t('Batalkan langganan?', 'Cancel subscription?'),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
        ),
        content: Text(
          s.t(
            'Tampilan 3D serta riwayat sensor 7 & 30 hari akan terkunci kembali.',
            '3D View and 7 & 30-day sensor history will be locked again.',
          ),
          style: TextStyle(color: p.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel, style: TextStyle(color: p.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              s.t('Batalkan', 'Cancel Plan'),
              style: TextStyle(color: p.danger, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.read<AuthProvider>().cancelSubscription();
    if (!context.mounted) return;
    if (err != null) {
      AppToast.error(context, err);
    } else {
      AppToast.info(
        context,
        s.t('Langganan Dibatalkan', 'Subscription Cancelled'),
        subtitle: s.t(
          'Akun kembali ke paket Gratis',
          'Account reverted to Free plan',
        ),
      );
    }
  }
}

class _FreeOfferCard extends StatelessWidget {
  final PreferencesProvider prefs;
  const _FreeOfferCard({required this.prefs});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    final offerQuote = PlanCatalog.quote(
      tier: prefs.selectedTier,
      audience: prefs.subscriptionAudience,
      months: prefs.selectedMonths,
    );
    final audienceLabel = offerQuote.isFamily ? s.family : s.individual;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.cyan.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.diamond_outlined, size: 20, color: p.cyan),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${offerQuote.tierName} • $audienceLabel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.cyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  s.t(
                    'Hemat ${offerQuote.discountPercent}%',
                    'Save ${offerQuote.discountPercent}%',
                  ),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: p.accentText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rupiah(offerQuote.monthlyPrice),
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: p.text,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 2),
                child: Text(
                  s.t('/bln', '/mo'),
                  style: TextStyle(fontSize: 12.5, color: p.muted),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  rupiah(offerQuote.originalMonthlyPrice),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.muted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            s.t(
              'Ditagih ${rupiah(offerQuote.totalBill)} untuk ${offerQuote.months} bln, lalu ${rupiah(offerQuote.originalMonthlyPrice)}/bln',
              'Billed ${rupiah(offerQuote.totalBill)} for ${offerQuote.months} mo, then ${rupiah(offerQuote.originalMonthlyPrice)}/mo',
            ),
            style: TextStyle(fontSize: 12, color: p.muted),
          ),
          const SizedBox(height: 12),
          for (final b in [
            s.t('Riwayat sensor hingga 30 hari & ekspor CSV',
                'Up to 30-day sensor history & CSV export'),
            s.t('Akses penuh Tampilan Digital Twin 3D 360°',
                'Full 360° 3D Digital Twin View access'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, size: 16, color: p.green),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b,
                      style: TextStyle(fontSize: 12.5, color: p.text),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: p.cyan,
                foregroundColor: p.onCyan,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                s.t('Lihat Paket Langganan', 'View Subscription Plans'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _SubscriptionTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? p.cyan.withValues(alpha: 0.08) : p.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? p.cyan.withValues(alpha: 0.75) : p.border,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? p.accentText : p.muted,
                ),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: p.cyan,
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? p.accentText : p.text,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: selected ? p.subtle : p.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferencesCard extends StatelessWidget {
  final PreferencesProvider prefs;
  const _PreferencesCard({required this.prefs});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    Widget appearanceSegment(AppAppearance mode, String label) {
      final active = prefs.appearance == mode;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => prefs.setAppearance(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 28,
          constraints: const BoxConstraints(minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.cyan : Colors.transparent,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? p.onCyan : p.muted,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          // Row 1: Bahasa
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            onTap: () => showLanguageSheet(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(Icons.language_rounded, size: 20, color: p.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.language,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: p.text,
                      ),
                    ),
                  ),
                  Text(
                    prefs.isEn ? 'English' : 'Bahasa Indonesia',
                    style: TextStyle(fontSize: 13.5, color: p.muted),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: p.border, indent: 12, endIndent: 12),
          // Row 2: Tampilan (Gelap | Terang | Otomatis)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(Icons.dark_mode_outlined, size: 20, color: p.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.appearance,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                      color: p.text,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: p.inputBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      appearanceSegment(AppAppearance.dark, s.dark),
                      const SizedBox(width: 2),
                      appearanceSegment(AppAppearance.light, s.light),
                      const SizedBox(width: 2),
                      appearanceSegment(AppAppearance.system, s.auto),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountMenuCard extends StatelessWidget {
  final VoidCallback onResetDemo;
  final VoidCallback onLogout;

  const _AccountMenuCard({
    required this.onResetDemo,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    void open(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    final items = <Widget>[
      _MenuRow(
        icon: Icons.credit_card_rounded,
        label: s.paymentMethods,
        onTap: () => open(const PaymentMethodsScreen()),
      ),
      _MenuRow(
        icon: Icons.receipt_long_rounded,
        label: s.paymentHistory,
        onTap: () => open(const BillingHistoryScreen()),
      ),
      _MenuRow(
        icon: Icons.notifications_none_rounded,
        label: s.notifications,
        onTap: () => HomeShell.selectTab(context, 2),
      ),
      _MenuRow(
        icon: Icons.dns_outlined,
        label: s.t('Koneksi Server (IP VM)', 'Server Connection (VM IP)'),
        onTap: () => showConnectionDialog(context),
      ),
      _MenuRow(
        icon: Icons.help_outline_rounded,
        label: s.helpSupport,
        onTap: () => open(const HelpScreen()),
      ),
      _MenuRow(
        icon: Icons.logout_rounded,
        label: s.signOut,
        color: p.danger,
        showChevron: false,
        onTap: onLogout,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            items[i],
            if (i < items.length - 1)
              Divider(height: 1, color: p.border, indent: 12, endIndent: 12),
          ],
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool showChevron;

  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = color ?? p.text;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color ?? p.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ),
            if (showChevron)
              Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
          ],
        ),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  final UserModel user;
  const _EditProfileDialog({required this.user});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.user.name);
  late final TextEditingController _username =
      TextEditingController(text: widget.user.username);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final s = S.read(context);
    final nav = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context
        .read<AuthProvider>()
        .updateProfile(name: _name.text, username: _username.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    nav.pop();
    AppToast.success(
      context,
      s.t('Profil Diperbarui', 'Profile Updated'),
      subtitle: '@${_username.text.trim()}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    return AlertDialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: p.border),
      ),
      title: Text(
        s.editProfile,
        style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
      ),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              style: TextStyle(color: p.text),
              decoration: InputDecoration(labelText: s.fullName),
              validator: (v) => Validators.required(v, s.fullName),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _username,
              style: TextStyle(color: p.text),
              decoration: InputDecoration(labelText: s.username),
              validator: Validators.username,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: p.danger, fontSize: 12.5),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(s.cancel, style: TextStyle(color: p.muted)),
        ),
        ElevatedButton(
          onPressed: _busy ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: p.cyan,
            foregroundColor: p.onCyan,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _busy
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: p.onCyan,
                  ),
                )
              : Text(
                  s.t('Simpan', 'Save'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
        ),
      ],
    );
  }
}
