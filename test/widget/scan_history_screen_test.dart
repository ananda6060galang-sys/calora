import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calora/core/services/food_search_service.dart';
import 'package:calora/core/services/scan_history_service.dart';
import 'package:calora/core/theme/app_theme.dart';
import 'package:calora/features/diary/food_diary_screen.dart';
import 'package:calora/features/diary/providers/food_search_provider.dart';
import 'package:calora/features/diary/providers/scan_history_provider.dart';
import 'package:calora/features/diary/widgets/ai_scanner_sheet.dart';
import 'package:calora/features/diary/widgets/scan_history_screen.dart';
import 'package:calora/models/scan_history_item.dart';

class _MapAssetLoader extends AssetLoader {
  const _MapAssetLoader(this.translations);
  final Map<String, Map<String, dynamic>> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return translations[locale.languageCode];
  }
}

class _FakeScanHistoryNotifier extends ScanHistoryNotifier {
  _FakeScanHistoryNotifier(List<ScanHistoryItem> initial)
      : super(ScanHistoryService()) {
    state = initial;
  }

  @override
  Future<void> load() async {}

  @override
  Future<void> deleteScan(String id) async {
    state = state.where((e) => e.id != id).toList();
  }

  @override
  Future<void> clearHistory() async {
    state = [];
  }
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

  Widget wrapScreen(List<ScanHistoryItem> items) {
    return EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('id')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('id'),
      assetLoader: _MapAssetLoader(translations),
      child: ProviderScope(
        overrides: [
          foodSearchServiceProvider.overrideWithValue(MockFoodSearchService()),
          scanHistoryProvider.overrideWith(
            (ref) => _FakeScanHistoryNotifier(items),
          ),
        ],
        child: Builder(
          builder: (context) => MaterialApp(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            theme: AppTheme.light,
            home: const ScanHistoryScreen(),
          ),
        ),
      ),
    );
  }

  testWidgets(
      'ScanHistoryScreen groups by date, filters cleanly, and opens existing AddFoodSheet on tap',
      (tester) async {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    final items = [
      ScanHistoryItem(
        id: 'scan-1',
        foodName: 'Nasi Goreng Ayam',
        calories: 480,
        proteinG: 18,
        carbsG: 56,
        fatG: 19,
        scannedAt: now,
        scanType: ScanType.ai,
        portionGrams: 280,
        servingLabel: '1 piring (280g)',
        suggestedMeal: 'Lunch',
      ),
      ScanHistoryItem(
        id: 'scan-2',
        foodName: 'Susu Ultra Cokelat',
        calories: 160,
        proteinG: 8,
        carbsG: 20,
        fatG: 5,
        scannedAt: yesterday,
        scanType: ScanType.barcode,
        portionGrams: 250,
        servingLabel: '1 kotak (250ml)',
        barcode: '8998009010224',
        suggestedMeal: 'Snack',
      ),
    ];

    await tester.pumpWidget(wrapScreen(items));
    await tester.pumpAndSettle();

    // Grouped date headers + items visible
    expect(find.text('HARI INI'), findsOneWidget);
    expect(find.text('KEMARIN'), findsOneWidget);
    expect(find.text('Nasi Goreng Ayam'), findsOneWidget);
    expect(find.text('Susu Ultra Cokelat'), findsOneWidget);

    // Segmented filter: Barcode
    await tester.tap(find.text('Barcode'));
    await tester.pumpAndSettle();
    expect(find.text('Nasi Goreng Ayam'), findsNothing);
    expect(find.text('Susu Ultra Cokelat'), findsOneWidget);

    // Back to Semua
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    expect(find.text('Nasi Goreng Ayam'), findsOneWidget);

    // Tapping item opens existing AddFoodSheet detail modal (from Food Search)
    await tester.tap(find.text('Nasi Goreng Ayam'));
    await tester.pumpAndSettle();

    expect(find.byType(AddFoodSheet), findsOneWidget);
    expect(find.text('Total 480'), findsOneWidget);

    // Closing AddFoodSheet returns cleanly to ScanHistoryScreen (not search)
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();

    expect(find.byType(AddFoodSheet), findsNothing);
    expect(find.text('Riwayat Scan'), findsOneWidget);
  });

  testWidgets(
      'ScanHistoryScreen opens existing AiScannerSheet photo detail when imagePath exists',
      (tester) async {
    // Minimal valid 1x1 transparent PNG bytes
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    );
    final tempDir = Directory.systemTemp.createTempSync('calora_scan_test_');
    final tempImage = File('${tempDir.path}/coffee.png');
    tempImage.writeAsBytesSync(pngBytes);
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final itemWithPhoto = ScanHistoryItem(
      id: 'scan-coffee',
      foodName: 'Iced Americano',
      calories: 15,
      proteinG: 0.3,
      carbsG: 3.0,
      fatG: 0.0,
      scannedAt: DateTime.now(),
      scanType: ScanType.ai,
      portionGrams: 350,
      servingLabel: '1 gelas (350ml)',
      imagePath: tempImage.path,
      suggestedMeal: 'Breakfast',
    );

    await tester.pumpWidget(wrapScreen([itemWithPhoto]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iced Americano'));
    await tester.pumpAndSettle();

    // Must push existing AiScannerSheet food detail view with photo, title, and back arrow on left
    expect(find.byType(AiScannerSheet), findsOneWidget);
    expect(find.byType(AddFoodSheet), findsNothing);
    expect(find.text('Detail Makanan'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(AiScannerSheet), findsNothing);
    expect(find.text('Riwayat Scan'), findsOneWidget);
  });
}
