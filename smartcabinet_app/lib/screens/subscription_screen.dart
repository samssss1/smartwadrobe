import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/l10n.dart';
import '../core/plan.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/preferences_provider.dart';
import '../widgets/app_toast.dart';
import 'help_screen.dart';
import 'payment_methods_screen.dart';

/// Halaman Paket Langganan sesuai layar Figma `10 · Subscription plans` (node 18:472 / 230:1432).
class SubscriptionScreen extends StatefulWidget {
  final bool syncFromActivePlanOnOpen;

  const SubscriptionScreen({
    super.key,
    this.syncFromActivePlanOnOpen = false,
  });

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.syncFromActivePlanOnOpen) return;
      final user = context.read<AuthProvider>().user;
      if (user != null && user.isPro) {
        final prefs = context.read<PreferencesProvider>();
        prefs.setSelectedTier(user.planTier);
        prefs.setSubscriptionAudience(user.planAudience);
        prefs.setSelectedMonths(user.planMonths);
      }
    });
  }

  Future<void> _subscribe({
    required PlanQuote quote,
    required String audienceLabel,
  }) async {
    final s = S.read(context);
    final nav = Navigator.of(context);
    final auth = context.read<AuthProvider>();

    setState(() => _busy = true);
    await Future.delayed(const Duration(milliseconds: 600));
    final err = await auth.subscribe(
      tier: quote.tier,
      audience: quote.audience,
      months: quote.months,
      paymentMethod: selectedPayment.value,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (err != null) {
      AppToast.error(context, err);
      return;
    }
    nav.pop();
    AppToast.success(
      context,
      s.t(
        'Paket ${quote.tierName} Diaktifkan',
        '${quote.tierName} Plan Activated',
      ),
      subtitle:
          '$audienceLabel • ${quote.months} ${s.t('bln', 'mo')} — ${rupiah(quote.totalBill)}',
      icon: Icons.workspace_premium_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    final user = context.watch<AuthProvider>().user;
    final isPro = user?.isPro ?? false;
    final s = S.of(context);
    final p = context.palette;

    final audience = PlanCatalog.normalizeAudience(prefs.subscriptionAudience);
    final isFamily = audience == 'family';
    final audienceLabel = isFamily ? s.family : s.individual;
    final months = PlanCatalog.normalizeMonths(prefs.selectedMonths);
    final selectedTierKey = PlanCatalog.normalizeTier(prefs.selectedTier);

    final basicQuote =
        PlanCatalog.quote(tier: 'basic', audience: audience, months: months);
    final proQuote =
        PlanCatalog.quote(tier: 'pro', audience: audience, months: months);
    final maxQuote =
        PlanCatalog.quote(tier: 'max', audience: audience, months: months);

    bool isCurrentActive(PlanQuote q) =>
        isPro &&
        user != null &&
        user.planTier == q.tier &&
        user.planAudience == q.audience &&
        user.planMonths == q.months;

    final plans = [
      _PlanSpec(
        quote: basicQuote,
        badge: isCurrentActive(basicQuote)
            ? s.t('Paket Aktif', 'Active Plan')
            : null,
        discount: s.t(
          'Hemat ${basicQuote.discountPercent}%',
          'Save ${basicQuote.discountPercent}%',
        ),
        features: [
          s.t('Pemantauan suhu, kelembapan & udara real-time',
              'Real-time temperature, humidity & air monitoring'),
          s.t('Kontrol manual & mode otomatis',
              'Manual controls & automated threshold rules'),
          s.t(
            isFamily
                ? 'Riwayat sensor 7 hari & akses keluarga (hingga 6 akun)'
                : 'Riwayat sensor 7 hari & ekspor CSV mingguan',
            isFamily
                ? '7-day sensor history & family sharing (up to 6 users)'
                : '7-day processed sensor history & weekly CSV export',
          ),
        ],
      ),
      _PlanSpec(
        quote: proQuote,
        badge: isCurrentActive(proQuote)
            ? s.t('Paket Aktif', 'Active Plan')
            : s.t('Populer', 'Popular'),
        discount: s.t(
          'Hemat ${proQuote.discountPercent}%',
          'Save ${proQuote.discountPercent}%',
        ),
        features: [
          s.t('Riwayat analitik lengkap hingga 30 hari',
              'Full analytics history up to 30 days'),
          s.t('Tampilan Digital Twin 3D 360° & peta panas',
              '360° 3D Digital Twin view & interior thermal map'),
          s.t('Ekspor laporan sensor ke CSV', 'Export sensor logs to CSV'),
          s.t(
            isFamily
                ? 'Berbagi akses hingga 6 anggota keluarga & notifikasi cerdas'
                : 'Notifikasi peringatan cerdas real-time',
            isFamily
                ? 'Share with up to 6 family members & smart alerts'
                : 'Smart real-time threshold alert notifications',
          ),
        ],
      ),
      _PlanSpec(
        quote: maxQuote,
        badge: isCurrentActive(maxQuote)
            ? s.t('Paket Aktif', 'Active Plan')
            : null,
        discount: s.t(
          'Hemat ${maxQuote.discountPercent}%',
          'Save ${maxQuote.discountPercent}%',
        ),
        features: [
          s.t('Semua fitur paket Pro tanpa batas',
              'Everything in Pro without limits'),
          s.t(
            isFamily
                ? 'Berbagi akses hingga 6 anggota keluarga & multi-lemari'
                : 'Dukungan multi-lemari & sinkronisasi prioritas',
            isFamily
                ? 'Share up to 6 family members & multi-wardrobe support'
                : 'Multi-wardrobe support & priority cloud sync',
          ),
          s.t('Cadangan otomatis & dukungan prioritas 24/7',
              'Automated cloud backups & 24/7 priority support'),
        ],
      ),
    ];

    final selectedIndex = switch (selectedTierKey) {
      'basic' => 0,
      'max' => 2,
      _ => 1,
    };
    final chosen = plans[selectedIndex];
    final q = chosen.quote;
    final sameAsActive = isCurrentActive(q);

    final ctaText = !isPro
        ? s.t(
            'Berlangganan ${q.tierName} ($audienceLabel) • ${rupiah(q.totalBill)}',
            'Subscribe ${q.tierName} ($audienceLabel) • ${rupiah(q.totalBill)}',
          )
        : sameAsActive
            ? s.t(
                'Perpanjang Paket ${q.tierName} • ${rupiah(q.totalBill)}',
                'Extend ${q.tierName} Plan • ${rupiah(q.totalBill)}',
              )
            : s.t(
                'Ubah ke Paket ${q.tierName} ($audienceLabel) • ${rupiah(q.totalBill)}',
                'Switch to ${q.tierName} ($audienceLabel) • ${rupiah(q.totalBill)}',
              );

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                // --- Header & Navigasi Paket (node 18:473) ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: p.text,
                              ),
                            ),
                            Text(
                              s.t('Paket Langganan', 'Subscription Plans'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const HelpScreen(),
                                ),
                              ),
                              icon: Icon(
                                Icons.help_outline_rounded,
                                size: 21,
                                color: p.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Audience underline tabs (Individu | Keluarga)
                      Row(
                        children: [
                          Expanded(
                            child: _AudienceTab(
                              label: s.individual,
                              active: !isFamily,
                              onTap: () =>
                                  prefs.setSubscriptionAudience('individual'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _AudienceTab(
                              label: s.family,
                              active: isFamily,
                              onTap: () =>
                                  prefs.setSubscriptionAudience('family'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Duration selector (1 bln | 3 bln | 6 bln | 12 bln)
                      Container(
                        height: 40,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            for (final m in PlanCatalog.durations)
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => prefs.setSelectedMonths(m),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: months == m
                                          ? p.cyan
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      s.t('$m bln', '$m mo'),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: months == m
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color:
                                            months == m ? p.onCyan : p.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // --- Daftar Kartu Paket (node 18:502) ---
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
                    children: [
                      for (var i = 0; i < plans.length; i++) ...[
                        _PlanCard(
                          spec: plans[i],
                          selected: selectedIndex == i,
                          perMonthSuffix: s.t('/bln', '/mo'),
                          totalSummaryText: months == 1
                              ? s.t(
                                  'Total tagihan 1 bulan: ${rupiah(plans[i].quote.totalBill)}',
                                  '1-month total: ${rupiah(plans[i].quote.totalBill)}',
                                )
                              : s.t(
                                  'Total ${rupiah(plans[i].quote.totalBill)} untuk $months bln (${rupiah(plans[i].quote.monthlyPrice)} × $months)',
                                  'Total ${rupiah(plans[i].quote.totalBill)} for $months mo (${rupiah(plans[i].quote.monthlyPrice)} × $months)',
                                ),
                          onTap: () =>
                              prefs.setSelectedTier(plans[i].quote.tier),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Pemilih metode pembayaran
                      ValueListenableBuilder<String>(
                        valueListenable: selectedPayment,
                        builder: (context, method, _) => InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PaymentMethodsScreen(),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.border),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.credit_card_rounded,
                                  size: 20,
                                  color: p.muted,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.paymentMethods,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: p.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        method,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: p.text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  s.t('Ubah', 'Change'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.accentText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // --- Sticky Subscription Action (node 18:575) ---
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: BoxDecoration(
                    color: p.bg,
                    border: Border(top: BorderSide(color: p.border)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _busy
                              ? null
                              : () => _subscribe(
                                    quote: q,
                                    audienceLabel: audienceLabel,
                                  ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: p.cyan,
                            foregroundColor: p.onCyan,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _busy
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.3,
                                    color: p.onCyan,
                                  ),
                                )
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    ctaText,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.t(
                          'Ditagih ${rupiah(q.totalBill)} untuk ${q.months} bulan ($audienceLabel), lalu ${rupiah(q.originalMonthlyPrice)}/bln.',
                          'Billed ${rupiah(q.totalBill)} for ${q.months} mo ($audienceLabel), then ${rupiah(q.originalMonthlyPrice)}/mo.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: p.muted),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        s.t(
                          'Mode simulasi akademik: tidak ada dana nyata yang ditarik. Bisa dibatalkan kapan saja.',
                          'Academic simulation mode: no real charges applied. Cancel anytime.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: p.subtle),
                      ),
                    ],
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

class _AudienceTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _AudienceTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? p.accentText : p.muted,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 2.5,
            decoration: BoxDecoration(
              color: active ? p.cyan : p.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanSpec {
  final PlanQuote quote;
  final String? badge;
  final String discount;
  final List<String> features;

  const _PlanSpec({
    required this.quote,
    required this.badge,
    required this.discount,
    required this.features,
  });
}

class _PlanCard extends StatelessWidget {
  final _PlanSpec spec;
  final bool selected;
  final String perMonthSuffix;
  final String totalSummaryText;
  final VoidCallback onTap;

  const _PlanCard({
    required this.spec,
    required this.selected,
    required this.perMonthSuffix,
    required this.totalSummaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final q = spec.quote;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? p.cyan.withValues(alpha: 0.06) : p.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? p.cyan : p.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Plan header (height 44)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  Icon(
                    Icons.diamond_outlined,
                    size: 19,
                    color: selected ? p.cyan : p.muted,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    q.tierName,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                  if (spec.badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.cyan.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        spec.badge!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: p.accentText,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    spec.discount,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: p.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: selected ? p.cyan : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            selected ? p.cyan : p.muted.withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? Icon(Icons.check_rounded, size: 13, color: p.onCyan)
                        : null,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),

            // Plan details
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        rupiah(q.monthlyPrice),
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          color: p.text,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2, left: 2),
                        child: Text(
                          perMonthSuffix,
                          style: TextStyle(fontSize: 12.5, color: p.muted),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          rupiah(q.originalMonthlyPrice),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.muted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    totalSummaryText,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? p.accentText : p.muted,
                    ),
                  ),
                  const SizedBox(height: 11),
                  for (final f in spec.features)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: p.cyan,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              f,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                color: p.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
