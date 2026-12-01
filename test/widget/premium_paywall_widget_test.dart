import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:calora/core/theme/app_theme.dart';
import 'package:calora/features/premium/premium_paywall_screen.dart';
import 'package:calora/features/premium/widgets/contextual_paywall_sheet.dart';
import 'package:calora/features/premium/widgets/free_vs_premium_table.dart';
import 'package:calora/features/premium/widgets/usage_quota_badge.dart';
import 'package:calora/features/profile/profile_screen.dart';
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

  Widget wrapApp(Widget child, {ThemeMode themeMode = ThemeMode.light}) {
    return EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('id')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      assetLoader: _MapAssetLoader(translations),
      child: ProviderScope(
        child: Builder(
          builder: (context) => MaterialApp(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: Scaffold(body: child),
          ),
        ),
      ),
    );
  }

  testWidgets('1. UsageQuotaBadge shows remaining scans and hides for Pro', (tester) async {
    const freeQuota = FeatureQuota(
      feature: AiFeature.scanFood,
      isPremium: false,
      used: 2,
      limit: 3,
      remaining: 1,
      periodKey: '2026-11-25',
      isLoaded: true,
    );

    await tester.pumpWidget(
      wrapApp(const UsageQuotaBadge(quota: freeQuota, isDark: false)),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 of 3 free scans used today'), findsOneWidget);

    await tester.pumpWidget(
      wrapApp(
        UsageQuotaBadge(
          quota: freeQuota.copyWith(isPremium: true),
          isDark: false,
          showProBadge: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 of 3 free scans used today'), findsNothing);
  });

  testWidgets('2. ContextualPaywallSheet renders AI Scanner, AI Insights, and Feature prompts cleanly', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapApp(
        const SingleChildScrollView(
          child: ContextualPaywallSheet(
            type: ContextualPaywallType.aiScannerLimit,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("You're out of AI scans!"), findsOneWidget);
    expect(find.text('Unlock Unlimited Scans'), findsOneWidget);
    expect(find.text('Maybe Later'), findsOneWidget);

    await tester.pumpWidget(
      wrapApp(
        const SingleChildScrollView(
          child: ContextualPaywallSheet(
            type: ContextualPaywallType.aiInsightsLimit,
          ),
        ),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your next insight is waiting.'), findsOneWidget);
    expect(find.text('Explore Premium'), findsOneWidget);

    await tester.pumpWidget(
      wrapApp(
        const SingleChildScrollView(
          child: ContextualPaywallSheet(
            type: ContextualPaywallType.premiumFeature,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('This one is for Premium members.'), findsOneWidget);
    expect(find.text('See Premium Benefits'), findsOneWidget);
    expect(find.text('Not Now'), findsOneWidget);
  });

  testWidgets('3. FreeVsPremiumComparisonCard displays Free core & AI limits accurately', (tester) async {
    await tester.pumpWidget(
      wrapApp(const FreeVsPremiumComparisonCard(isDark: false)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Food Diary'), findsOneWidget);
    expect(find.text('Barcode Scanner'), findsOneWidget);
    expect(find.text('AI Food Scanner'), findsOneWidget);
    expect(find.text('3 / day'), findsOneWidget);
    expect(find.text('1 / week'), findsOneWidget);
    expect(find.text('Unlimited'), findsNWidgets(2));
  });

  testWidgets('4. PremiumPaywallScreen matches reference layout with Calora copy and honest billing flow', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapApp(const PremiumPaywallScreen(), themeMode: ThemeMode.light),
    );
    await tester.pumpAndSettle();

    expect(find.text('Get Unlimited\nAccess'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Rp 15.000'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Rp 39.000'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('Rp 249.000'), findsOneWidget);
    expect(find.text('Save 47%'), findsOneWidget);
    expect(find.text('Unlimited AI food photo scans'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsNothing);
    expect(find.text('Restore Purchase'), findsOneWidget);
    expect(find.text('Compare Plans'), findsOneWidget);

    // Open Compare Plans modal sheet -> displays FreeVsPremiumComparisonCard
    await tester.tap(find.text('Compare Plans'));
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w is FreeVsPremiumComparisonCard), findsOneWidget);
    Navigator.of(tester.element(find.byType(FreeVsPremiumComparisonCard))).pop();
    await tester.pumpAndSettle();

    // Switch plan to Weekly -> reveals Weekly benefits cleanly
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('Instant meal calories & macro estimation'), findsOneWidget);

    // Tap primary CTA -> honestly reports store billing is not connected
    await tester.ensureVisible(find.text('Start 7-Day Free Trial'));
    await tester.tap(find.text('Start 7-Day Free Trial'));
    await tester.pumpAndSettle();

    expect(find.text('Store Billing Not Connected Yet'), findsOneWidget);
  });

  testWidgets('5. CaloraProBadge renders cleanly in light and dark modes without bolt icon or overflow', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrapApp(
        Center(
          child: SizedBox(
            width: 180,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Flexible(
                  child: Text(
                    'VeryLongCaloraMemberDisplayName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                CaloraProBadge(
                  isDark: true,
                  onTap: () => tapped = true,
                ),
              ],
            ),
          ),
        ),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PRO'), findsOneWidget);
    expect(find.byIcon(Icons.bolt_rounded), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.byType(CaloraProBadge));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });
}
