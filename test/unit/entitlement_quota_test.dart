import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calora/core/services/ai_insights_service.dart';
import 'package:calora/core/services/ai_scanner_service.dart';
import 'package:calora/core/services/subscription_service.dart';
import 'package:calora/models/ai_quota.dart';
import 'package:calora/models/user_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FeatureQuota & AiQuotaState Tests', () {
    test('1. Free quota tracks remaining, almost exhausted, and exhausted states', () {
      const twoUsed = FeatureQuota(
        feature: AiFeature.scanFood,
        isPremium: false,
        used: 2,
        limit: 3,
        remaining: 1,
        periodKey: '2026-11-25',
        isLoaded: true,
      );
      expect(twoUsed.isExhausted, isFalse);
      expect(twoUsed.isAlmostExhausted, isTrue);
      expect(twoUsed.progress, closeTo(2 / 3, 0.001));

      final threeUsed = twoUsed.copyWith(used: 3, remaining: 0);
      expect(threeUsed.isExhausted, isTrue);
      expect(threeUsed.isAlmostExhausted, isFalse);
      expect(threeUsed.progress, equals(1.0));
    });

    test('2. Premium entitlement bypasses exhaustion checks', () {
      final proQuota = FeatureQuota.fromJson({
        'feature': 'scan_food',
        'isPremium': true,
        'used': 0,
        'limit': 3,
        'remaining': 3,
        'periodKey': '2026-11-25',
      });
      expect(proQuota.isPremium, isTrue);
      expect(proQuota.isExhausted, isFalse);
      expect(proQuota.progress, equals(0.0));
    });

    test('3. UTC day key and ISO week key format consistently', () {
      final sample = DateTime.utc(2026, 11, 25, 14, 30);
      expect(FeatureQuota.utcDayKey(sample), equals('2026-11-25'));
      expect(FeatureQuota.utcIsoWeekKey(sample), equals('2026-W48'));
    });
  });

  group('AiScannerService Server Quota Enforcement Parsing', () {
    late XFile dummyImage;

    setUp(() async {
      final tempFile = File('${Directory.systemTemp.path}/calora_test_plate.jpg');
      await tempFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]);
      dummyImage = XFile(tempFile.path);
    });

    test('4. Parses 200 success with server quota envelope', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'model': 'gemini-3.1-flash-lite',
            'confidence': 0.91,
            'ingredients': ['Rice', 'Chicken'],
            'food': {
              'id': 'ai_1',
              'name': 'Chicken Rice',
              'servingLabel': '1 plate (280g)',
              'calories': 520,
              'proteinG': 32,
              'carbsG': 58,
              'fatG': 16,
              'portionGrams': 280,
            },
            'quota': {
              'feature': 'scan_food',
              'isPremium': false,
              'used': 1,
              'limit': 3,
              'remaining': 2,
              'periodKey': '2026-11-25',
            },
          }),
          200,
        );
      });

      final service = AiScannerService(httpClient: client);
      final res = await service.scanFoodImage(dummyImage);

      expect(res.success, isTrue);
      expect(res.errorType, equals(AiScanErrorType.none));
      expect(res.quota, isNotNull);
      expect(res.quota!.used, equals(1));
      expect(res.quota!.remaining, equals(2));
    });

    test('5. Maps HTTP 429 QUOTA_EXCEEDED to quotaExceeded state', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'code': 'QUOTA_EXCEEDED',
            'error': 'Free daily AI food scan limit reached.',
            'quota': {
              'feature': 'scan_food',
              'isPremium': false,
              'used': 3,
              'limit': 3,
              'remaining': 0,
              'periodKey': '2026-11-25',
            },
          }),
          429,
        );
      });

      final service = AiScannerService(httpClient: client);
      final res = await service.scanFoodImage(dummyImage);

      expect(res.success, isFalse);
      expect(res.errorType, equals(AiScanErrorType.quotaExceeded));
      expect(res.quota, isNotNull);
      expect(res.quota!.isExhausted, isTrue);
    });

    test('6. Distinguishes server/network error from quota exhaustion', () async {
      final serverClient = MockClient((_) async => http.Response('{"error":"Down"}', 502));
      final serverRes = await AiScannerService(httpClient: serverClient).scanFoodImage(dummyImage);
      expect(serverRes.errorType, equals(AiScanErrorType.server));
      expect(serverRes.errorType, isNot(equals(AiScanErrorType.quotaExceeded)));

      final authClient = MockClient((_) async => http.Response('{"error":"Unauthorized"}', 401));
      final authRes = await AiScannerService(httpClient: authClient).scanFoodImage(dummyImage);
      expect(authRes.errorType, equals(AiScanErrorType.authExpired));

      final netClient = MockClient((_) async => throw const SocketException('Offline'));
      final netRes = await AiScannerService(httpClient: netClient).scanFoodImage(dummyImage);
      expect(netRes.errorType, equals(AiScanErrorType.network));
    });
  });

  group('AiInsightsService Quota & Network Differentiation', () {
    final testProfile = UserProfile(
      name: 'Test User',
      dateOfBirth: DateTime(2000, 1, 1),
      gender: Gender.male,
      heightCm: 175,
      weightKg: 70,
      activityLevel: ActivityLevel.moderate,
      goal: Goal.maintainWeight,
    );

    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('7. Surfaces quotaExceeded on 429 during forceRefresh', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'code': 'QUOTA_EXCEEDED',
            'error': 'Free weekly AI insights limit reached.',
            'quota': {
              'feature': 'generate_insights',
              'isPremium': false,
              'used': 1,
              'limit': 1,
              'remaining': 0,
              'periodKey': '2026-W48',
            },
          }),
          429,
        );
      });

      final service = AiInsightsService(httpClient: client);
      final res = await service.fetchReportDetailed(
        profile: testProfile,
        avgCalories: 2100,
        avgProtein: 110,
        avgCarbs: 240,
        avgFat: 65,
        loggedDaysCount: 5,
        recentFoods: ['Nasi Putih', 'Tempe'],
        mealDistribution: {'breakfast': 25, 'lunch': 40, 'dinner': 25, 'snack': 10},
        locale: 'en',
        forceRefresh: true,
      );

      expect(res.isQuotaExceeded, isTrue);
      expect(res.errorType, equals(AiInsightErrorType.quotaExceeded));
      expect(res.quota, isNotNull);
      expect(res.quota!.isExhausted, isTrue);
    });

    test('8. Returns network error on explicit refresh failure instead of false upsell', () async {
      final client = MockClient((_) async => throw const SocketException('No internet'));
      final service = AiInsightsService(httpClient: client);

      final res = await service.fetchReportDetailed(
        profile: testProfile,
        avgCalories: 2100,
        avgProtein: 110,
        avgCarbs: 240,
        avgFat: 65,
        loggedDaysCount: 5,
        recentFoods: ['Nasi Putih'],
        mealDistribution: {'breakfast': 25, 'lunch': 40, 'dinner': 25, 'snack': 10},
        locale: 'en',
        forceRefresh: true,
      );

      expect(res.isQuotaExceeded, isFalse);
      expect(res.errorType, equals(AiInsightErrorType.network));
    });
  });

  group('SubscriptionService Modular Payment Boundary', () {
    test('9. Honest providerNotConfigured status when billing SDK is absent', () async {
      const subService = CaloraSubscriptionService();
      expect(subService.isBillingProviderConfigured, isFalse);

      final purchase = await subService.purchasePlan(
        SubscriptionPlan.yearly,
        withTrial: true,
      );
      expect(
        purchase.status,
        equals(SubscriptionPurchaseStatus.providerNotConfigured),
      );

      final restore = await subService.restorePurchases();
      expect(
        restore.status,
        equals(SubscriptionPurchaseStatus.providerNotConfigured),
      );
    });
  });
}
