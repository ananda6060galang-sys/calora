import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calora/core/theme/app_theme.dart';
import 'package:calora/features/diary/widgets/scanner_hud_widgets.dart';
import 'package:calora/features/premium/widgets/usage_quota_badge.dart';
import 'package:calora/models/ai_quota.dart';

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

  Widget wrap(Widget child, {Locale locale = const Locale('id')}) {
    return EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('id')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: locale,
      assetLoader: _MapAssetLoader(translations),
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: AppTheme.dark,
          home: Scaffold(body: Center(child: child)),
        ),
      ),
    );
  }

  testWidgets('UsageQuotaBadge renders minimalist camera pill without sparkle or progress bar',
      (tester) async {
    const quota = FeatureQuota(
      feature: AiFeature.scanFood,
      isPremium: false,
      used: 0,
      limit: 3,
      remaining: 3,
      periodKey: '2026-12-01',
      isLoaded: true,
    );

    await tester.pumpWidget(
      wrap(
        const UsageQuotaBadge(
          quota: quota,
          isDark: true,
          onDarkCameraOverlay: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 tersisa'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome_outlined), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.pumpWidget(
      wrap(
        UsageQuotaBadge(
          quota: quota.copyWith(used: 3, remaining: 0),
          isDark: true,
          onDarkCameraOverlay: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kuota habis · Upgrade'), findsOneWidget);
  });

  testWidgets('ScannerStatusHud cycles stages smoothly and supports cancel',
      (tester) async {
    var cancelled = false;
    await tester.pumpWidget(
      wrap(
        ScannerStatusHud(
          stages: const [
            'Mengenali hidangan...',
            'Menghitung porsi...',
            'Menyusun nutrisi...',
          ],
          stageInterval: const Duration(milliseconds: 200),
          cancelLabel: 'Batal',
          onCancel: () => cancelled = true,
        ),
      ),
    );

    await tester.pump();
    expect(find.text('Mengenali hidangan...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pump(const Duration(milliseconds: 220));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Menghitung porsi...'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pump();
    expect(cancelled, isTrue);
  });
}
