/// AI features subject to Free vs Premium quota enforcement.
enum AiFeature {
  scanFood('scan_food', 3),
  generateInsights('generate_insights', 1);

  const AiFeature(this.dbName, this.freeLimit);

  final String dbName;
  final int freeLimit;

  static AiFeature? fromDbName(String? name) {
    for (final f in values) {
      if (f.dbName == name) return f;
    }
    return null;
  }
}

/// Server-synced quota snapshot for a single AI feature.
class FeatureQuota {
  const FeatureQuota({
    required this.feature,
    required this.isPremium,
    required this.used,
    required this.limit,
    required this.remaining,
    required this.periodKey,
    this.isLoaded = false,
  });

  factory FeatureQuota.initial(AiFeature feature, {bool isPremium = false}) {
    final limit = feature.freeLimit;
    return FeatureQuota(
      feature: feature,
      isPremium: isPremium,
      used: 0,
      limit: limit,
      remaining: limit,
      periodKey: feature == AiFeature.scanFood ? utcDayKey() : utcIsoWeekKey(),
      isLoaded: false,
    );
  }

  factory FeatureQuota.fromJson(
    Map<String, dynamic> json, {
    AiFeature? fallbackFeature,
  }) {
    final feature = AiFeature.fromDbName(json['feature']?.toString()) ??
        fallbackFeature ??
        AiFeature.scanFood;
    final isPremium = json['isPremium'] as bool? ??
        json['is_premium'] as bool? ??
        false;
    final limit = (json['limit'] as num?)?.toInt() ?? feature.freeLimit;
    final used = (json['used'] as num?)?.toInt() ?? 0;
    final rawRemaining = (json['remaining'] as num?)?.toInt();
    final remaining = isPremium
        ? limit
        : (rawRemaining ?? (limit - used).clamp(0, limit));

    return FeatureQuota(
      feature: feature,
      isPremium: isPremium,
      used: used.clamp(0, 9999),
      limit: limit,
      remaining: remaining.clamp(0, limit),
      periodKey: (json['periodKey'] ?? json['period_key'] ?? '').toString(),
      isLoaded: true,
    );
  }

  final AiFeature feature;
  final bool isPremium;
  final int used;
  final int limit;
  final int remaining;
  final String periodKey;
  final bool isLoaded;

  bool get isExhausted => !isPremium && remaining <= 0;

  bool get isAlmostExhausted => !isPremium && remaining == 1 && limit > 1;

  double get progress {
    if (isPremium || limit <= 0) return 0.0;
    return (used / limit).clamp(0.0, 1.0);
  }

  FeatureQuota copyWith({
    bool? isPremium,
    int? used,
    int? limit,
    int? remaining,
    String? periodKey,
    bool? isLoaded,
  }) {
    return FeatureQuota(
      feature: feature,
      isPremium: isPremium ?? this.isPremium,
      used: used ?? this.used,
      limit: limit ?? this.limit,
      remaining: remaining ?? this.remaining,
      periodKey: periodKey ?? this.periodKey,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  /// Formats UTC day period key (`YYYY-MM-DD`) matching Edge Functions.
  static String utcDayKey([DateTime? now]) {
    final u = (now ?? DateTime.now()).toUtc();
    final m = u.month.toString().padLeft(2, '0');
    final d = u.day.toString().padLeft(2, '0');
    return '${u.year}-$m-$d';
  }

  /// Formats UTC ISO-8601 week key (`YYYY-Www`) matching Edge Functions.
  static String utcIsoWeekKey([DateTime? now]) {
    final u = (now ?? DateTime.now()).toUtc();
    final d = DateTime.utc(u.year, u.month, u.day);
    final dayNum = d.weekday; // 1 = Monday .. 7 = Sunday
    final thursday = d.add(Duration(days: 4 - dayNum));
    final yearStart = DateTime.utc(thursday.year, 1, 1);
    final weekNo = ((thursday.difference(yearStart).inDays + 1) / 7).ceil();
    return '${thursday.year}-W${weekNo.toString().padLeft(2, '0')}';
  }
}

/// Unified entitlement + usage quota snapshot across AI features.
class AiQuotaState {
  const AiQuotaState({
    required this.isPremium,
    required this.scanFood,
    required this.generateInsights,
    this.isLoading = false,
    this.errorMessage,
  });

  factory AiQuotaState.initial({bool isPremium = false}) {
    return AiQuotaState(
      isPremium: isPremium,
      scanFood: FeatureQuota.initial(AiFeature.scanFood, isPremium: isPremium),
      generateInsights: FeatureQuota.initial(
        AiFeature.generateInsights,
        isPremium: isPremium,
      ),
      isLoading: false,
    );
  }

  final bool isPremium;
  final FeatureQuota scanFood;
  final FeatureQuota generateInsights;
  final bool isLoading;
  final String? errorMessage;

  FeatureQuota quotaFor(AiFeature feature) {
    switch (feature) {
      case AiFeature.scanFood:
        return scanFood;
      case AiFeature.generateInsights:
        return generateInsights;
    }
  }

  AiQuotaState copyWith({
    bool? isPremium,
    FeatureQuota? scanFood,
    FeatureQuota? generateInsights,
    bool? isLoading,
    String? errorMessage,
  }) {
    final nextPremium = isPremium ?? this.isPremium;
    return AiQuotaState(
      isPremium: nextPremium,
      scanFood: (scanFood ?? this.scanFood).copyWith(isPremium: nextPremium),
      generateInsights: (generateInsights ?? this.generateInsights)
          .copyWith(isPremium: nextPremium),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}
