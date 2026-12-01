import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/supabase_config.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/notifications/providers/meal_reminder_provider.dart';
import 'features/splash/splash_screen.dart';

List<CameraDescription> appCameras = [];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  // Camera discovery is deferred lazily to the AI Scanner sheet so cold start stays fast.
  Future<void> initNotifications() async {
    if (kIsWeb) return;
    try {
      await NotificationService.instance.initialize();
      await MealReminderNotifier.resyncSavedSchedules();
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  await Future.wait<void>([
    initNotifications(),
    Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    ),
  ]);

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('id')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const ProviderScope(child: CaloraApp()),
    ),
  );
}

class CaloraScrollBehavior extends MaterialScrollBehavior {
  const CaloraScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }
}

class CaloraApp extends ConsumerWidget {
  const CaloraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Calora',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const CaloraScrollBehavior(),
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      themeMode: mode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const SplashScreen(),
    );
  }
}
