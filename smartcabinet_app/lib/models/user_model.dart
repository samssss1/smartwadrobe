import '../core/plan.dart';

class UserModel {
  final int id;
  final String name;
  final String username;
  final String email;
  final bool isPro;
  final String planTier; // 'basic' | 'pro' | 'max'
  final String planAudience; // 'individual' | 'family'
  final int planMonths; // 1, 3, 6, 12
  final int? planPricePaid;
  final String? paymentMethod;
  final DateTime? proStartedAt;
  final DateTime? proEndsAt;
  final String? avatarUrl;

  UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.isPro,
    this.planTier = 'pro',
    this.planAudience = 'individual',
    this.planMonths = 3,
    this.planPricePaid,
    this.paymentMethod,
    this.proStartedAt,
    this.proEndsAt,
    this.avatarUrl,
  });

  /// Paket Pro dan Max membuka fitur penuh (Riwayat 30 hari + Tampilan 3D).
  bool get hasFullProFeatures => isPro && planTier != 'basic';

  /// Paket Basic, Pro, dan Max semuanya membuka Riwayat 7 hari.
  bool get hasWeeklyHistory => isPro;

  String get planTierName => PlanCatalog.tierDisplayName(planTier);

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'] as int,
        name: j['name'] as String,
        username: j['username'] as String,
        email: j['email'] as String,
        isPro: j['is_pro'] == true || j['is_pro'] == 1,
        planTier: PlanCatalog.normalizeTier(j['plan_tier'] as String?),
        planAudience:
            PlanCatalog.normalizeAudience(j['plan_audience'] as String?),
        planMonths: PlanCatalog.normalizeMonths(
          (j['plan_months'] as num?)?.toInt(),
        ),
        planPricePaid: (j['plan_price_paid'] as num?)?.toInt(),
        paymentMethod: j['payment_method'] as String?,
        proStartedAt: DateTime.tryParse('${j['pro_started_at'] ?? ''}'),
        proEndsAt: DateTime.tryParse('${j['pro_ends_at'] ?? ''}'),
        avatarUrl: j['avatar_url'] as String?,
      );
}
