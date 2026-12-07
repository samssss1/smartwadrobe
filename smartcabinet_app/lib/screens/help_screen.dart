import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../core/theme.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    final faq = [
      (
        s.t(
          'Bagaimana cara menyalakan Peltier otomatis?',
          'How do I automate the Peltier cooler?',
        ),
        s.t(
          'Atur ambang batas suhu di tab Pengaturan lalu tekan Simpan Konfigurasi. Setelah itu aktifkan Mode Otomatis di Dashboard atau Pengaturan.',
          'Set the temperature threshold in the Settings tab and tap Save Configuration. Then enable Auto Mode on the Dashboard or Settings screen.',
        ),
      ),
      (
        s.t(
          'Apa perbedaan Mode Manual dan Otomatis?',
          'What is the difference between Manual and Auto Mode?',
        ),
        s.t(
          'Mode Manual: Anda menyalakan/mematikan perangkat secara langsung. Mode Otomatis: Pendingin Peltier (suhu panas), Kipas Pembuangan (kelembapan tinggi), serta Lampu Pijar (suhu terlalu dingin atau saat pintu lemari dibuka pemilik) bekerja otomatis tanpa intervensi manual.',
          'Manual Mode: You toggle devices directly. Auto Mode: Peltier Cooler (high temp), Exhaust Fan (high humidity), and Incandescent Lamp (too cold or when door is opened by owner) run automatically.',
        ),
      ),
      (
        s.t(
          'Apa saja keuntungan paket Pro?',
          'What is included in the Pro plan?',
        ),
        s.t(
          'Akses penuh ke Riwayat & Analitik hingga 30 hari, ekspor CSV, serta Tampilan Digital Twin 3D 360° dengan peta panas interior.',
          'Full access to 30-day History & Analytics, CSV export, and the 360° 3D Digital Twin View with interior thermal map.',
        ),
      ),
      (
        s.t(
          'Bagaimana cara mengganti tema Gelap/Terang atau Bahasa?',
          'How do I switch Dark/Light theme or Language?',
        ),
        s.t(
          'Buka tab Profil → bagian Preferensi untuk mengganti Bahasa (Indonesia / English) maupun Tampilan (Gelap / Terang / Otomatis).',
          'Open the Profile tab → Preferences section to switch Language (Indonesian / English) or Appearance (Dark / Light / Auto).',
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(
          s.helpSupport,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.text,
          ),
        ),
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  s.t('Pertanyaan Umum', 'Frequently Asked Questions'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < faq.length; i++) ...[
                        Theme(
                          data: Theme.of(context).copyWith(
                            dividerColor: Colors.transparent,
                          ),
                          child: ExpansionTile(
                            iconColor: p.accentText,
                            collapsedIconColor: p.muted,
                            title: Text(
                              faq[i].$1,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                            childrenPadding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                faq[i].$2,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < faq.length - 1)
                          Divider(
                            height: 1,
                            color: p.border,
                            indent: 16,
                            endIndent: 16,
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.cyan.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.mail_outline_rounded,
                          size: 20,
                          color: p.accentText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.t('Hubungi Kami', 'Contact Support'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'support@smartcabinet.local',
                              style: TextStyle(fontSize: 12.5, color: p.muted),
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
        ),
      ),
    );
  }
}
