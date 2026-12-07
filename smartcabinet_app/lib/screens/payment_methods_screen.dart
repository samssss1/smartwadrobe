import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../core/plan.dart';
import '../core/theme.dart';

/// Metode pembayaran simulasi: memilih salah satu metode dari daftar.
class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(
          s.paymentMethods,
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
            child: ValueListenableBuilder<String>(
              valueListenable: selectedPayment,
              builder: (context, selected, _) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  for (final m in kPaymentMethods)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => selectedPayment.value = m,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: m == selected
                                ? p.cyan.withValues(alpha: 0.08)
                                : p.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: m == selected ? p.cyan : p.border,
                              width: m == selected ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                m.contains('Kartu')
                                    ? Icons.credit_card_rounded
                                    : m.contains('Bank')
                                        ? Icons.account_balance_rounded
                                        : Icons.account_balance_wallet_rounded,
                                size: 20,
                                color: m == selected ? p.accentText : p.muted,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  m,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.text,
                                  ),
                                ),
                              ),
                              Icon(
                                m == selected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 21,
                                color: m == selected
                                    ? p.cyan
                                    : p.muted.withValues(alpha: 0.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    s.t(
                      'Mode simulasi: metode pembayaran belum terhubung ke payment gateway nyata.',
                      'Simulation mode: payment methods are not connected to a live payment gateway.',
                    ),
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
