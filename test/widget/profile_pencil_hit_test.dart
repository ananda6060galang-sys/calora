import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:calora/core/services/food_request_service.dart';
import 'package:calora/core/services/weight_log_service.dart';
import 'package:calora/core/theme/app_theme.dart';
import 'package:calora/features/auth/providers/auth_provider.dart';
import 'package:calora/features/diary/providers/food_request_provider.dart';
import 'package:calora/features/profile/profile_screen.dart';
import 'package:calora/features/profile/providers/weight_log_provider.dart';
import 'package:calora/models/food_request.dart';
import 'package:calora/models/weight_log.dart';

class _MapAssetLoader extends AssetLoader {
  const _MapAssetLoader(this.translations);
  final Map<String, Map<String, dynamic>> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return translations[locale.languageCode];
  }
}

class _StubFoodRequestNotifier extends FoodRequestNotifier {
  _StubFoodRequestNotifier(super.service);

  @override
  Future<void> reload() async {}
}

class _StubWeightLogNotifier extends WeightLogNotifier {
  _StubWeightLogNotifier(super.ref, super.service);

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

  testWidgets('Tapping pencil icon on ProfileScreen opens photo picker sheet', (tester) async {
    final dummyClient = SupabaseClient(
      'https://example.supabase.co',
      'dummy-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('id')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('id'),
        assetLoader: _MapAssetLoader(translations),
        child: ProviderScope(
          overrides: [
            supabaseClientProvider.overrideWithValue(dummyClient),
            currentUserProvider.overrideWithValue(null),
            foodRequestProvider.overrideWith(
              (ref) => _StubFoodRequestNotifier(FoodRequestService(dummyClient)),
            ),
            weightLogProvider.overrideWith(
              (ref) => _StubWeightLogNotifier(ref, WeightLogService(dummyClient)),
            ),
          ],
          child: Builder(
            builder: (context) => MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              theme: AppTheme.light,
              home: const ProfileScreen(),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final pencilFinder = find.byIcon(Icons.edit_rounded);
    expect(pencilFinder, findsOneWidget);

    await tester.tap(pencilFinder);
    await tester.pumpAndSettle();

    // Must open ProfilePhotoSheet (Change Profile Photo / Ubah Foto Profil)
    expect(find.text('Ubah Foto Profil'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    expect(find.text('Ambil Foto'), findsOneWidget);

    // Ensure non-empty models don't trigger unused warnings
    expect(const <FoodRequest>[], isEmpty);
    expect(const <WeightLog>[], isEmpty);
  });
}
