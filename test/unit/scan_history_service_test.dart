import 'dart:convert';
import 'dart:io';

import 'package:calora/core/services/scan_history_service.dart';
import 'package:calora/features/diary/providers/ai_scanner_provider.dart';
import 'package:calora/features/diary/providers/scan_history_provider.dart';
import 'package:calora/features/diary/widgets/ai_scanner_sheet.dart';
import 'package:calora/models/scan_history_item.dart';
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

  group('ScanHistoryService per-account isolation', () {
    test('separates scan history strictly by userId and ignores legacy global key', () async {
      final service = ScanHistoryService();
      final itemA = ScanHistoryItem(
        id: 'scan_a1',
        foodName: 'Nasi Goreng User A',
        calories: 450,
        proteinG: 20,
        carbsG: 55,
        fatG: 15,
        scannedAt: DateTime(2026, 12, 1, 12, 0),
        scanType: ScanType.ai,
      );
      final itemB = ScanHistoryItem(
        id: 'scan_b1',
        foodName: 'Gado Gado User B',
        calories: 380,
        proteinG: 18,
        carbsG: 40,
        fatG: 14,
        scannedAt: DateTime(2026, 12, 1, 13, 0),
        scanType: ScanType.barcode,
      );

      // Seed legacy global key to confirm authenticated accounts do not inherit it.
      SharedPreferences.setMockInitialValues({
        'calora_scan_history_v1': [itemA.toJson()],
      });

      expect(await service.getHistory(userId: 'user-a'), isEmpty);

      await service.addItem(itemA, userId: 'user-a');
      await service.addItem(itemB, userId: 'user-b');

      final historyA = await service.getHistory(userId: 'user-a');
      final historyB = await service.getHistory(userId: 'user-b');
      final historyGuest = await service.getHistory(userId: null);

      expect(historyA.map((e) => e.id), ['scan_a1']);
      expect(historyB.map((e) => e.id), ['scan_b1']);
      expect(historyGuest, isEmpty);

      // Clearing User A's history leaves User B's history intact.
      await service.clearAll(userId: 'user-a');
      expect(await service.getHistory(userId: 'user-a'), isEmpty);
      expect((await service.getHistory(userId: 'user-b')).map((e) => e.id), ['scan_b1']);
    });

    test('ScanHistoryNotifier isolates state per userId instance', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ScanHistoryService();

      final notifierA = ScanHistoryNotifier(service, userId: 'user-a');
      await notifierA.addScan(
        id: 'id-a',
        foodName: 'Soto Ayam A',
        calories: 320,
        proteinG: 22,
        carbsG: 30,
        fatG: 10,
        scanType: ScanType.ai,
      );

      final notifierB = ScanHistoryNotifier(service, userId: 'user-b');
      await notifierB.load();
      expect(notifierB.state, isEmpty);

      final notifierAReloaded = ScanHistoryNotifier(service, userId: 'user-a');
      await notifierAReloaded.load();
      expect(notifierAReloaded.state.length, 1);
      expect(notifierAReloaded.state.first.foodName, 'Soto Ayam A');
    });
  });

  testWidgets('Cancelling (X) after AI estimate returns to AI camera and keeps estimate in scan history',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final service = ScanHistoryService();
    final container = ProviderContainer(
      overrides: [
        scanHistoryProvider.overrideWith(
          (ref) => ScanHistoryNotifier(service, userId: 'user-test'),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('id')],
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          startLocale: const Locale('en'),
          assetLoader: _MapAssetLoader(translations),
          child: Builder(
            builder: (context) => MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: Scaffold(
                body: AiScannerSheet(date: DateTime(2026, 12, 1)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    // Simulate a completed AI estimation result
    container.read(aiScannerProvider.notifier).loadMockScanResult();
    await tester.pumpAndSettle();

    expect(find.text('Nasi Goreng Spesial'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    // Tap X ("silang" / cancel) -> returns to AI camera while preserving successful estimate in history
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(container.read(aiScannerProvider).status, AiScannerStatus.idle);
    expect(container.read(aiScannerProvider).recognizedFood, isNull);
    expect(container.read(scanHistoryProvider).length, 1);
    expect(container.read(scanHistoryProvider).first.foodName, 'Nasi Goreng Spesial');
    expect(find.text('Nasi Goreng Spesial'), findsNothing);
    // Still inside AiScannerSheet (camera screen), NOT popped out
    expect(find.byType(AiScannerSheet), findsOneWidget);
  });
}
