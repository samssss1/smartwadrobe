import 'package:flutter/foundation.dart';

class PlanQuote {
  final String tier; // 'basic' | 'pro' | 'max'
  final String tierName; // 'Basic' | 'Pro' | 'Max'
  final String audience; // 'individual' | 'family'
  final int months; // 1, 3, 6, 12
  final int monthlyPrice;
  final int originalMonthlyPrice;
  final int totalBill;
  final int discountPercent;

  const PlanQuote({
    required this.tier,
    required this.tierName,
    required this.audience,
    required this.months,
    required this.monthlyPrice,
    required this.originalMonthlyPrice,
    required this.totalBill,
    required this.discountPercent,
  });

  bool get isFamily => audience == 'family';
}

/// Katalog harga terpusat (100% identik dengan SubscriptionController::PRICING di backend).
class PlanCatalog {
  static const List<String> tiers = ['basic', 'pro', 'max'];
  static const List<int> durations = [1, 3, 6, 12];

  static const Map<String, Map<String, int>> _normalMonthly = {
    'basic': {'individual': 25000, 'family': 40000},
    'pro': {'individual': 50000, 'family': 80000},
    'max': {'individual': 85000, 'family': 136000},
  };

  static const Map<String, Map<String, Map<int, int>>> _promoMonthly = {
    'basic': {
      'individual': {1: 14000, 3: 12000, 6: 10500, 12: 9000},
      'family': {1: 22000, 3: 19000, 6: 17000, 12: 14500},
    },
    'pro': {
      'individual': {1: 23000, 3: 20000, 6: 17500, 12: 15000},
      'family': {1: 37000, 3: 32000, 6: 28000, 12: 24000},
    },
    'max': {
      'individual': {1: 40500, 3: 35000, 6: 31000, 12: 26500},
      'family': {1: 64500, 3: 56000, 6: 49500, 12: 42000},
    },
  };

  static String normalizeTier(String? raw) {
    final t = (raw ?? '').trim().toLowerCase();
    return tiers.contains(t) ? t : 'pro';
  }

  static String normalizeAudience(String? raw) {
    return (raw ?? '').trim().toLowerCase() == 'family'
        ? 'family'
        : 'individual';
  }

  static int normalizeMonths(int? raw) {
    return (raw != null && durations.contains(raw)) ? raw : 3;
  }

  static String tierDisplayName(String tier) => switch (normalizeTier(tier)) {
        'basic' => 'Basic',
        'max' => 'Max',
        _ => 'Pro',
      };

  static PlanQuote quote({
    required String tier,
    required String audience,
    required int months,
  }) {
    final normTier = normalizeTier(tier);
    final normAud = normalizeAudience(audience);
    final normMonths = normalizeMonths(months);

    final monthly = _promoMonthly[normTier]![normAud]![normMonths]!;
    final original = _normalMonthly[normTier]![normAud]!;
    final total = monthly * normMonths;
    final discPct = (((original - monthly) / original) * 100).round();

    return PlanQuote(
      tier: normTier,
      tierName: tierDisplayName(normTier),
      audience: normAud,
      months: normMonths,
      monthlyPrice: monthly,
      originalMonthlyPrice: original,
      totalBill: total,
      discountPercent: discPct,
    );
  }
}

/// Konstanta kompatibilitas untuk referensi default paket Pro Individu.
class Plan {
  static const String name = 'Pro';
  static const int firstMonthPrice = 20000;
  static const int normalPrice = 50000;
  static const List<String> benefits = [
    'Riwayat sensor hingga 30 hari',
    'Akses 3D View',
  ];
}

/// Metode pembayaran simulasi (mode akademik).
const kPaymentMethods = [
  'GoPay',
  'OVO',
  'DANA',
  'Transfer Bank (BCA)',
  'Kartu Kredit/Debit',
];

final ValueNotifier<String> selectedPayment = ValueNotifier<String>('GoPay');
