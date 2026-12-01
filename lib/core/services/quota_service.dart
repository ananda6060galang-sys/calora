import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/ai_quota.dart';

/// Reads authoritative server-side entitlement (`profiles.is_premium`) and
/// usage counts (`ai_usage_counters`) via Supabase RPCs.
class QuotaService {
  QuotaService({SupabaseClient? supabaseClient})
      : _explicitClient = supabaseClient;

  final SupabaseClient? _explicitClient;

  SupabaseClient? get _client {
    if (_explicitClient != null) return _explicitClient;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<FeatureQuota?> fetchFeatureQuota(AiFeature feature) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) {
      return null;
    }

    final periodKey = feature == AiFeature.scanFood
        ? FeatureQuota.utcDayKey()
        : FeatureQuota.utcIsoWeekKey();

    try {
      final response = await client.rpc(
        'get_ai_quota_status',
        params: {
          'p_feature': feature.dbName,
          'p_period_key': periodKey,
          'p_limit': feature.freeLimit,
        },
      ).timeout(const Duration(seconds: 6));

      if (response is Map<String, dynamic>) {
        return FeatureQuota.fromJson(response, fallbackFeature: feature);
      }
      if (response is Map) {
        return FeatureQuota.fromJson(
          Map<String, dynamic>.from(response),
          fallbackFeature: feature,
        );
      }
    } catch (e) {
      debugPrint('[QuotaService] Failed to fetch ${feature.dbName} quota: $e');
    }
    return null;
  }

  Future<AiQuotaState?> fetchAllQuotas() async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) {
      return null;
    }

    final results = await Future.wait([
      fetchFeatureQuota(AiFeature.scanFood),
      fetchFeatureQuota(AiFeature.generateInsights),
    ]);

    final scanQuota = results[0];
    final insightQuota = results[1];
    if (scanQuota == null && insightQuota == null) {
      return null;
    }

    final isPremium =
        (scanQuota?.isPremium ?? false) || (insightQuota?.isPremium ?? false);

    return AiQuotaState(
      isPremium: isPremium,
      scanFood: scanQuota ??
          FeatureQuota.initial(AiFeature.scanFood, isPremium: isPremium),
      generateInsights: insightQuota ??
          FeatureQuota.initial(
            AiFeature.generateInsights,
            isPremium: isPremium,
          ),
      isLoading: false,
    );
  }
}
