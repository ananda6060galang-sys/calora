import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_service.dart';

/// Available Calora Pro subscription plan tiers.
enum SubscriptionPlan {
  weekly,
  monthly,
  yearly,
}

/// Outcome of an attempted subscription or restore action.
enum SubscriptionPurchaseStatus {
  providerNotConfigured,
  purchased,
  restored,
  cancelled,
  error,
}

class SubscriptionPurchaseResult {
  const SubscriptionPurchaseResult({
    required this.status,
    this.message,
  });

  final SubscriptionPurchaseStatus status;
  final String? message;
}

/// Modular payment & billing abstraction for Calora Pro.
///
/// Replace [CaloraSubscriptionService] with a store-backed implementation
/// (e.g., `in_app_purchase` or RevenueCat + server receipt verification webhook)
/// when production billing is approved and configured.
abstract class SubscriptionService {
  bool get isBillingProviderConfigured;

  Future<SubscriptionPurchaseResult> purchasePlan(
    SubscriptionPlan plan, {
    required bool withTrial,
  });

  Future<SubscriptionPurchaseResult> restorePurchases();
}

/// Default production stub: does NOT grant fake entitlement or fake billing.
/// Honestly reports [SubscriptionPurchaseStatus.providerNotConfigured] until
/// a real store billing provider is wired.
class CaloraSubscriptionService implements SubscriptionService {
  const CaloraSubscriptionService();

  @override
  bool get isBillingProviderConfigured => false;

  @override
  Future<SubscriptionPurchaseResult> purchasePlan(
    SubscriptionPlan plan, {
    required bool withTrial,
  }) async {
    return const SubscriptionPurchaseResult(
      status: SubscriptionPurchaseStatus.providerNotConfigured,
      message:
          'In-app billing provider is not configured yet. Store purchase verification is required before live activation.',
    );
  }

  @override
  Future<SubscriptionPurchaseResult> restorePurchases() async {
    return const SubscriptionPurchaseResult(
      status: SubscriptionPurchaseStatus.providerNotConfigured,
      message: 'No active store billing provider configured to restore.',
    );
  }
}

/// Isolated developer/QA simulation helper.
///
/// Explicitly separated from [SubscriptionService] so testing Free vs Premium
/// entitlement flows never masquerades as a real subscription purchase.
class DevPremiumSimulator {
  const DevPremiumSimulator._();

  /// Toggles `profiles.is_premium` in Supabase for the signed-in test account.
  /// Only intended for development/QA verification — never used as real billing.
  static Future<bool> setSimulatedPremium({
    required bool isPremium,
    SupabaseClient? supabaseClient,
  }) async {
    try {
      final client = supabaseClient ?? Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return false;
      await ProfileService(client).updatePremiumStatus(
        userId: user.id,
        isPremium: isPremium,
      );
      return true;
    } catch (e) {
      debugPrint('[DevPremiumSimulator] Failed to update simulated tier: $e');
      return false;
    }
  }
}
