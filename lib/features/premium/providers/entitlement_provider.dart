import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/services/quota_service.dart';
import '../../../core/services/subscription_service.dart';
import '../../../models/ai_quota.dart';
import '../../dashboard/providers/profile_provider.dart';

final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  return const CaloraSubscriptionService();
});

final quotaServiceProvider = Provider<QuotaService>((ref) {
  return QuotaService();
});

class QuotaNotifier extends StateNotifier<AiQuotaState> {
  QuotaNotifier({
    required QuotaService service,
    required bool initialIsPremium,
  })  : _service = service,
        super(AiQuotaState.initial(isPremium: initialIsPremium)) {
    refresh();
  }

  final QuotaService _service;

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final fetched = await _service.fetchAllQuotas();
      if (fetched != null) {
        state = fetched;
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  void syncPremiumFlag(bool isPremium) {
    if (state.isPremium != isPremium) {
      state = state.copyWith(isPremium: isPremium);
    }
  }

  void applyServerQuota(FeatureQuota quota) {
    switch (quota.feature) {
      case AiFeature.scanFood:
        state = state.copyWith(
          isPremium: quota.isPremium,
          scanFood: quota,
        );
        break;
      case AiFeature.generateInsights:
        state = state.copyWith(
          isPremium: quota.isPremium,
          generateInsights: quota,
        );
        break;
    }
  }
}

final quotaProvider = StateNotifierProvider<QuotaNotifier, AiQuotaState>((ref) {
  final service = ref.watch(quotaServiceProvider);
  final initialPremium = ref.read(userProfileProvider).isPremium;
  final notifier = QuotaNotifier(
    service: service,
    initialIsPremium: initialPremium,
  );

  // Keep entitlement aligned whenever userProfileProvider updates (e.g. login/profile refresh).
  ref.listen<bool>(
    userProfileProvider.select((p) => p.isPremium),
    (_, nextPremium) {
      notifier.syncPremiumFlag(nextPremium);
      notifier.refresh();
    },
  );

  return notifier;
});
