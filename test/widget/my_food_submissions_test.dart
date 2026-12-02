import 'dart:convert';
import 'dart:io';

import 'package:calora/core/services/category_service.dart';
import 'package:calora/core/services/food_request_service.dart';
import 'package:calora/core/theme/app_theme.dart';
import 'package:calora/features/diary/food_request_screen.dart';
import 'package:calora/features/diary/my_food_submissions_screen.dart';
import 'package:calora/features/diary/providers/food_request_provider.dart';
import 'package:calora/models/food_category.dart';
import 'package:calora/models/food_request.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MapAssetLoader extends AssetLoader {
  const _MapAssetLoader(this.translations);
  final Map<String, Map<String, dynamic>> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return translations[locale.languageCode];
  }
}

class _FakeFoodRequestService implements FoodRequestService {
  @override
  Future<List<FoodRequest>> fetchUserRequests() async => [];

  @override
  Future<FoodRequest?> submitRequest({
    required String foodName,
    required String categoryId,
    required String servingLabel,
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    String? notes,
    String? barcode,
  }) async =>
      null;

  @override
  Future<FoodRequest?> updateRequest({
    required String id,
    required String foodName,
    required String categoryId,
    required String servingLabel,
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    String? notes,
  }) async =>
      null;

  @override
  Future<void> withdrawRequest(String id) async {}
}

class _FakeFoodRequestNotifier extends FoodRequestNotifier {
  _FakeFoodRequestNotifier(List<FoodRequest> initial)
      : super(_FakeFoodRequestService()) {
    state = initial;
  }

  @override
  Future<void> reload() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, Map<String, dynamic>> translations;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    final enJson = jsonDecode(
      await File('assets/translations/en.json').readAsString(),
    ) as Map<String, dynamic>;
    final idJson = jsonDecode(
      await File('assets/translations/id.json').readAsString(),
    ) as Map<String, dynamic>;
    translations = {'en': enJson, 'id': idJson};
  });

  Widget wrapScreen(List<FoodRequest> items) {
    return EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('id')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('id'),
      assetLoader: _MapAssetLoader(translations),
      child: ProviderScope(
        overrides: [
          foodCategoriesProvider.overrideWith((ref) async => defaultFoodCategories),
          foodRequestProvider.overrideWith(
            (ref) => _FakeFoodRequestNotifier(items),
          ),
        ],
        child: Builder(
          builder: (context) => MaterialApp(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            theme: AppTheme.light,
            home: const MyFoodSubmissionsScreen(),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'displays needs_revision filter chip, feedback card, and Revise & Resubmit flow',
    (tester) async {
      final now = DateTime.now();
      final items = [
        FoodRequest(
          id: 'req-1',
          userId: 'user-1',
          foodName: 'Nasi Goreng Kampung',
          categoryId: 'cat-1',
          categoryName: 'Meal',
          servingLabel: '1 piring (250g)',
          calories: 480,
          proteinG: 14,
          carbsG: 65,
          fatG: 18,
          status: 'needs_revision',
          notes: 'Tolong lengkapi takaran gram porsi yang tepat.',
          createdAt: now,
        ),
        FoodRequest(
          id: 'req-2',
          userId: 'user-1',
          foodName: 'Ayam Bakar Madu',
          categoryId: 'cat-1',
          categoryName: 'Protein',
          servingLabel: '1 potong (150g)',
          calories: 290,
          proteinG: 28,
          carbsG: 12,
          fatG: 14,
          status: 'pending',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ];

      await tester.pumpWidget(wrapScreen(items));
      await tester.pumpAndSettle();

      // Filter chip & status pill & feedback note appear
      expect(find.text('Butuh Revisi (1)'), findsOneWidget);
      expect(find.text('Butuh Revisi'), findsOneWidget);
      expect(
        find.text('Tolong lengkapi takaran gram porsi yang tepat.'),
        findsOneWidget,
      );

      // Filter by needs_revision
      await tester.tap(find.text('Butuh Revisi (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Nasi Goreng Kampung'), findsOneWidget);
      expect(find.text('Ayam Bakar Madu'), findsNothing);

      // Open detail sheet & check Revise & Resubmit button
      await tester.tap(find.text('Nasi Goreng Kampung'));
      await tester.pumpAndSettle();

      expect(find.text('Revisi & Ajukan Ulang'), findsOneWidget);
      await tester.tap(find.text('Revisi & Ajukan Ulang'));
      await tester.pumpAndSettle();

      // Navigates to FoodRequestScreen showing curator feedback callout
      expect(find.byType(FoodRequestScreen), findsOneWidget);
      expect(
        find.text('Tolong lengkapi takaran gram porsi yang tepat.'),
        findsOneWidget,
      );
    },
  );
}
