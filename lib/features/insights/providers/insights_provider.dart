import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/ai_insights_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/ai_quota.dart';
import '../../../models/food.dart';
import '../../../models/user_profile.dart';
import '../../dashboard/providers/profile_provider.dart';
import '../../diary/providers/diary_provider.dart';
import '../../premium/providers/entitlement_provider.dart';
import '../models/insights_state.dart';

final aiInsightsServiceProvider = Provider<AiInsightsService>((ref) {
  return AiInsightsService();
});

final insightsProvider =
    StateNotifierProvider<InsightsNotifier, InsightsState>((ref) {
  final aiService = ref.watch(aiInsightsServiceProvider);
  final notifier = InsightsNotifier(
    profile: ref.read(userProfileProvider),
    diaryEntries: ref.read(diaryProvider),
    aiService: aiService,
    onQuotaUpdated: (quota) =>
        ref.read(quotaProvider.notifier).applyServerQuota(quota),
  );
  ref.listen<UserProfile>(userProfileProvider, (_, next) {
    notifier.syncInputs(profile: next);
  });
  ref.listen<List<DiaryEntry>>(diaryProvider, (_, next) {
    notifier.syncInputs(diaryEntries: next);
  });
  return notifier;
});

class InsightsNotifier extends StateNotifier<InsightsState> {
  InsightsNotifier({
    required UserProfile profile,
    required List<DiaryEntry> diaryEntries,
    required AiInsightsService aiService,
    void Function(FeatureQuota quota)? onQuotaUpdated,
  })  : _profile = profile,
        _diaryEntries = diaryEntries,
        _aiService = aiService,
        _onQuotaUpdated = onQuotaUpdated,
        super(_calculateState(
          profile: profile,
          diaryEntries: diaryEntries,
          isDemoMode: false,
          forceEmpty: false,
        )) {
    // Lazily load cached report or initial analysis on start
    _initAiReport();
  }

  UserProfile _profile;
  List<DiaryEntry> _diaryEntries;
  final AiInsightsService _aiService;
  final void Function(FeatureQuota quota)? _onQuotaUpdated;
  String _activeLocale = 'en';

  String _currentUserId() {
    try {
      return Supabase.instance.client.auth.currentUser?.id ?? 'anonymous';
    } catch (_) {
      return 'anonymous';
    }
  }

  Future<String> _resolveInitialLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('locale');
      if (saved != null && saved.isNotEmpty) {
        return saved.toLowerCase().startsWith('id') ? 'id' : 'en';
      }
    } catch (_) {}
    final sys = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return sys == 'id' ? 'id' : 'en';
  }

  /// Recalculates numeric insight metrics when profile or diary entries change
  /// without tearing down [InsightsNotifier] or re-running [_initAiReport].
  void syncInputs({
    UserProfile? profile,
    List<DiaryEntry>? diaryEntries,
  }) {
    if (profile != null) _profile = profile;
    if (diaryEntries != null) _diaryEntries = diaryEntries;
    final current = state;
    final updated = _calculateState(
      profile: _profile,
      diaryEntries: _diaryEntries,
      isDemoMode: current.isDemoMode,
      forceEmpty: current.isEmpty && !current.isDemoMode && _diaryEntries.isEmpty,
    );
    state = updated.copyWith(
      period: current.period,
      aiReport: current.aiReport,
      isLoadingAiReport: current.isLoadingAiReport,
      aiReportError: current.aiReportError,
      aiReportErrorType: current.aiReportErrorType,
    );
  }

  Future<void> _initAiReport() async {
    _activeLocale = await _resolveInitialLocale();
    final userId = _currentUserId();
    final cached = await _aiService.getCachedReport(userId, locale: _activeLocale);
    if (!mounted) return;
    if (cached != null) {
      state = state.copyWith(aiReport: cached);
    } else {
      await fetchAiReport(forceRefresh: false, locale: _activeLocale);
    }
  }

  /// Syncs the AI Coach report language with the active UI locale without
  /// burning quota if a localized report is already cached.
  Future<void> syncLocale(String locale) async {
    final normalized = locale.toLowerCase().startsWith('id') ? 'id' : 'en';
    if (normalized == _activeLocale && state.aiReport != null) return;
    _activeLocale = normalized;
    final userId = _currentUserId();
    final cached = await _aiService.getCachedReport(userId, locale: normalized);
    if (!mounted) return;
    if (cached != null) {
      state = state.copyWith(aiReport: cached);
    } else if (!state.isLoadingAiReport) {
      await fetchAiReport(forceRefresh: false, locale: normalized);
    }
  }

  Future<AiInsightErrorType> fetchAiReport({
    bool forceRefresh = false,
    String? locale,
  }) async {
    final effectiveLocale = locale ?? _activeLocale;
    _activeLocale = effectiveLocale;
    state = state.copyWith(
      isLoadingAiReport: true,
      aiReportError: null,
      aiReportErrorType: AiInsightErrorType.none,
    );
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 7));
      final recentEntries = _diaryEntries.where((e) {
        return e.date.isAfter(sevenDaysAgo);
      }).toList();

      final recentFoods = recentEntries
          .map((e) => e.food.name)
          .toSet()
          .take(15)
          .toList();

      int breakfastCals = 0;
      int lunchCals = 0;
      int dinnerCals = 0;
      int snackCals = 0;

      for (final e in recentEntries) {
        final meal = e.meal.toLowerCase();
        if (meal.contains('breakfast') || meal.contains('sarapan')) {
          breakfastCals += e.calories;
        } else if (meal.contains('lunch') || meal.contains('siang')) {
          lunchCals += e.calories;
        } else if (meal.contains('dinner') || meal.contains('malam')) {
          dinnerCals += e.calories;
        } else {
          snackCals += e.calories;
        }
      }

      final totalMealCals = breakfastCals + lunchCals + dinnerCals + snackCals;
      final mealDist = <String, int>{
        'breakfast': totalMealCals > 0 ? ((breakfastCals / totalMealCals) * 100).round() : 25,
        'lunch': totalMealCals > 0 ? ((lunchCals / totalMealCals) * 100).round() : 35,
        'dinner': totalMealCals > 0 ? ((dinnerCals / totalMealCals) * 100).round() : 30,
        'snack': totalMealCals > 0 ? ((snackCals / totalMealCals) * 100).round() : 10,
      };

      final res = await _aiService.fetchReportDetailed(
        profile: _profile,
        avgCalories: state.averageCalories,
        avgProtein: state.protein.currentG,
        avgCarbs: state.carbs.currentG,
        avgFat: state.fat.currentG,
        loggedDaysCount: state.loggedDaysCount,
        recentFoods: recentFoods.isNotEmpty
            ? recentFoods
            : ['Nasi Putih', 'Dada Ayam', 'Telur Rebus', 'Tempe'],
        mealDistribution: mealDist,
        locale: effectiveLocale,
        forceRefresh: forceRefresh,
      );

      if (res.quota != null) {
        _onQuotaUpdated?.call(res.quota!);
      }

      state = state.copyWith(
        aiReport: res.report ?? state.aiReport,
        isLoadingAiReport: false,
        aiReportError: res.errorMessage,
        aiReportErrorType: res.errorType,
      );
      return res.errorType;
    } catch (e) {
      state = state.copyWith(
        isLoadingAiReport: false,
        aiReportError: e.toString(),
        aiReportErrorType: AiInsightErrorType.network,
      );
      return AiInsightErrorType.network;
    }
  }

  void toggleDemoMode() {
    state = _calculateState(
      profile: _profile,
      diaryEntries: _diaryEntries,
      isDemoMode: !state.isDemoMode,
      forceEmpty: false,
    );
  }

  void toggleEmptyState() {
    if (state.isEmpty) {
      // Toggle to populated demo mode to inspect populated UI
      state = _calculateState(
        profile: _profile,
        diaryEntries: _diaryEntries,
        isDemoMode: true,
        forceEmpty: false,
      );
    } else {
      // Toggle to empty state
      state = _calculateState(
        profile: _profile,
        diaryEntries: _diaryEntries,
        isDemoMode: false,
        forceEmpty: true,
      );
    }
  }

  static String _getDayLabel(DateTime date) {
    try {
      return DateFormat.E().format(date);
    } catch (_) {
      return DateFormat.E('en').format(date);
    }
  }

  static String _getDayInitial(DateTime date) {
    try {
      final label = DateFormat.E().format(date);
      return label.isNotEmpty ? label.substring(0, 1).toUpperCase() : '';
    } catch (_) {
      final label = DateFormat.E('en').format(date);
      return label.isNotEmpty ? label.substring(0, 1).toUpperCase() : '';
    }
  }

  static InsightsState _calculateState({
    required UserProfile profile,
    required List<DiaryEntry> diaryEntries,
    required bool isDemoMode,
    required bool forceEmpty,
  }) {
    final targetCal = profile.dailyCalorieTarget > 0
        ? profile.dailyCalorieTarget
        : 2000.0;
    final targetProtein =
        profile.proteinTargetG > 0 ? profile.proteinTargetG : 120.0;
    final targetCarbs =
        profile.carbsTargetG > 0 ? profile.carbsTargetG : 250.0;
    final targetFat = profile.fatTargetG > 0 ? profile.fatTargetG : 65.0;

    if (forceEmpty) {
      return _buildEmptyState(
        targetCal,
        targetProtein,
        targetCarbs,
        targetFat,
      );
    }

    if (isDemoMode) {
      return _buildDemoState(
        targetCal,
        targetProtein,
        targetCarbs,
        targetFat,
      );
    }

    // REAL DATA CALCULATION FROM DIARY ENTRIES
    final now = DateTime.now();
    final List<DailyCalorieData> days = [];
    int loggedCount = 0;
    double totalCaloriesLogged = 0;
    double totalProteinLogged = 0;
    double totalCarbsLogged = 0;
    double totalFatLogged = 0;

    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: 6 - i));
      final dayEntries = diaryEntries.where(
        (e) => DateUtils.isSameDay(e.date, date),
      );

      final dayCalories = dayEntries.fold<int>(0, (sum, e) => sum + e.calories);
      final dayProtein =
          dayEntries.fold<double>(0, (sum, e) => sum + e.proteinG);
      final dayCarbs = dayEntries.fold<double>(0, (sum, e) => sum + e.carbsG);
      final dayFat = dayEntries.fold<double>(0, (sum, e) => sum + e.fatG);

      final isLogged = dayCalories > 0;
      if (isLogged) {
        loggedCount++;
        totalCaloriesLogged += dayCalories;
        totalProteinLogged += dayProtein;
        totalCarbsLogged += dayCarbs;
        totalFatLogged += dayFat;
      }

      days.add(
        DailyCalorieData(
          dayLabel: _getDayLabel(date),
          dayNumber: date.day,
          dayInitial: _getDayInitial(date),
          calories: dayCalories.toDouble(),
          targetCalories: targetCal,
          date: date,
          isToday: i == 6,
          isLogged: isLogged,
        ),
      );
    }

    // If 0 days are logged, return empty state
    if (loggedCount == 0) {
      return _buildEmptyState(
        targetCal,
        targetProtein,
        targetCarbs,
        targetFat,
      );
    }

    final avgCalories = totalCaloriesLogged / loggedCount;
    final avgProtein = totalProteinLogged / loggedCount;
    final avgCarbs = totalCarbsLogged / loggedCount;
    final avgFat = totalFatLogged / loggedCount;

    // Macro status labels
    String proteinStatus = 'insights.statusGood'.tr();
    if (avgProtein < targetProtein * 0.8) {
      proteinStatus = 'insights.statusLow'.tr();
    } else if (avgProtein >= targetProtein * 0.95) {
      proteinStatus = 'insights.statusTargetHit'.tr();
    }

    String carbsStatus = 'insights.statusGood'.tr();
    if (avgCarbs > targetCarbs * 1.15) {
      carbsStatus = 'insights.statusHigh'.tr();
    } else if (avgCarbs < targetCarbs * 0.75) {
      carbsStatus = 'insights.statusLow'.tr();
    } else {
      carbsStatus = 'insights.statusOnTrack'.tr();
    }

    String fatStatus = 'insights.statusOnTrack'.tr();
    if (avgFat > targetFat * 1.2) {
      fatStatus = 'insights.statusHigh'.tr();
    } else if (avgFat < targetFat * 0.75) {
      fatStatus = 'insights.statusLow'.tr();
    }

    // Dynamic Smart Insights
    final smartInsights = <SmartInsightItem>[];

    // 1. Protein Insight
    if (avgProtein < targetProtein * 0.85) {
      smartInsights.add(
        SmartInsightItem(
          icon: Icons.fitness_center_rounded,
          tag: 'insights.tagProtein'.tr(),
          title: 'insights.proteinLowTitle'.tr(),
          description: 'insights.proteinLowDesc'.tr(),
          recommendation: 'insights.proteinLowAction'.tr(),
          badgeColor: AppColors.protein,
        ),
      );
    } else {
      smartInsights.add(
        SmartInsightItem(
          icon: Icons.verified_rounded,
          tag: 'insights.tagProtein'.tr(),
          title: 'insights.proteinOnTargetTitle'.tr(),
          description: 'insights.proteinOnTargetDesc'.tr(),
          recommendation: 'insights.proteinOnTargetAction'.tr(),
          badgeColor: AppColors.protein,
        ),
      );
    }

    // 2. Calorie Insight
    final diff = avgCalories - targetCal;
    if (diff.abs() <= targetCal * 0.08) {
      smartInsights.add(
        SmartInsightItem(
          icon: Icons.track_changes_rounded,
          tag: 'insights.tagCalorieBalance'.tr(),
          title: 'insights.caloriesOnTrackTitle'.tr(),
          description: 'insights.caloriesOnTrackDesc'.tr(),
          recommendation: 'insights.caloriesOnTrackAction'.tr(),
          badgeColor: AppColors.accent,
        ),
      );
    } else if (diff < 0) {
      smartInsights.add(
        SmartInsightItem(
          icon: Icons.trending_down_rounded,
          tag: 'insights.tagCalorieBalance'.tr(),
          title: 'insights.caloriesBelowTargetTitle'.tr(),
          description: 'insights.caloriesBelowTargetDesc'.tr(args: ['${diff.abs().round()}']),
          recommendation: 'insights.caloriesBelowTargetAction'.tr(),
          badgeColor: AppColors.accent,
        ),
      );
    } else {
      smartInsights.add(
        SmartInsightItem(
          icon: Icons.trending_up_rounded,
          tag: 'insights.tagCalorieBalance'.tr(),
          title: 'insights.caloriesSurplusTitle'.tr(),
          description: 'insights.caloriesSurplusDesc'.tr(args: ['${diff.round()}']),
          recommendation: 'insights.caloriesSurplusAction'.tr(),
          badgeColor: AppColors.warning,
        ),
      );
    }

    // 3. Consistency Insight
    if (loggedCount >= 5) {
      smartInsights.add(
        SmartInsightItem(
          icon: Icons.calendar_today_rounded,
          tag: 'insights.tagHabit'.tr(),
          title: 'insights.consistencyStrongTitle'.tr(),
          description: 'insights.consistencyStrongDesc'.tr(args: ['$loggedCount']),
          recommendation: 'insights.consistencyStrongAction'.tr(),
          badgeColor: const Color(0xFF67B26F),
        ),
      );
    } else {
      smartInsights.add(
        SmartInsightItem(
          icon: Icons.edit_calendar_rounded,
          tag: 'insights.tagHabit'.tr(),
          title: 'insights.consistencyBuildTitle'.tr(),
          description: 'insights.consistencyBuildDesc'.tr(args: ['$loggedCount']),
          recommendation: 'insights.consistencyBuildAction'.tr(),
          badgeColor: const Color(0xFF67B26F),
        ),
      );
    }

    return InsightsState(
      period: InsightsPeriod.week,
      isEmpty: false,
      averageCalories: avgCalories,
      targetCalories: targetCal,
      calorieHistory: days,
      protein: MacroInsightItem(
        label: 'dashboard.protein'.tr(),
        currentG: avgProtein,
        targetG: targetProtein,
        color: AppColors.protein,
        statusLabel: proteinStatus,
      ),
      carbs: MacroInsightItem(
        label: 'dashboard.carbs'.tr(),
        currentG: avgCarbs,
        targetG: targetCarbs,
        color: AppColors.carbs,
        statusLabel: carbsStatus,
      ),
      fat: MacroInsightItem(
        label: 'dashboard.fat'.tr(),
        currentG: avgFat,
        targetG: targetFat,
        color: AppColors.fat,
        statusLabel: fatStatus,
      ),
      smartInsights: smartInsights,
      loggedDaysCount: loggedCount,
      totalDaysCount: 7,
      isDemoMode: false,
    );
  }

  static InsightsState _buildDemoState(
    double targetCal,
    double targetProtein,
    double targetCarbs,
    double targetFat,
  ) {
    final now = DateTime.now();
    const demoValues = [1820.0, 1950.0, 1780.0, 1890.0, 2020.0, 0.0, 1842.0];

    final List<DailyCalorieData> days = [];
    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: 6 - i));
      final val = demoValues[i];
      days.add(
        DailyCalorieData(
          dayLabel: _getDayLabel(date),
          dayNumber: date.day,
          dayInitial: _getDayInitial(date),
          calories: val,
          targetCalories: targetCal,
          date: date,
          isToday: i == 6,
          isLogged: val > 0,
        ),
      );
    }

    return InsightsState(
      period: InsightsPeriod.week,
      isEmpty: false,
      averageCalories: 1842,
      targetCalories: targetCal,
      calorieHistory: days,
      protein: MacroInsightItem(
        label: 'dashboard.protein'.tr(),
        currentG: 78,
        targetG: targetProtein,
        color: AppColors.protein,
        statusLabel: 'insights.statusLow'.tr(),
      ),
      carbs: MacroInsightItem(
        label: 'dashboard.carbs'.tr(),
        currentG: 210,
        targetG: targetCarbs,
        color: AppColors.carbs,
        statusLabel: 'insights.statusGood'.tr(),
      ),
      fat: MacroInsightItem(
        label: 'dashboard.fat'.tr(),
        currentG: 58,
        targetG: targetFat,
        color: AppColors.fat,
        statusLabel: 'insights.statusOnTrack'.tr(),
      ),
      smartInsights: [
        SmartInsightItem(
          icon: Icons.fitness_center_rounded,
          tag: 'insights.tagProtein'.tr(),
          title: 'insights.proteinLowTitle'.tr(),
          description: 'insights.proteinLowDesc'.tr(),
          recommendation: 'insights.proteinLowAction'.tr(),
          badgeColor: AppColors.protein,
        ),
        SmartInsightItem(
          icon: Icons.track_changes_rounded,
          tag: 'insights.tagCalorieBalance'.tr(),
          title: 'insights.caloriesOnTrackTitle'.tr(),
          description: 'insights.caloriesOnTrackDesc'.tr(),
          recommendation: 'insights.caloriesOnTrackAction'.tr(),
          badgeColor: AppColors.accent,
        ),
        SmartInsightItem(
          icon: Icons.calendar_today_rounded,
          tag: 'insights.tagHabit'.tr(),
          title: 'insights.consistencyStrongTitle'.tr(),
          description: 'insights.consistencyStrongDesc'.tr(args: ['6']),
          recommendation: 'insights.consistencyStrongAction'.tr(),
          badgeColor: const Color(0xFF67B26F),
        ),
      ],
      loggedDaysCount: 6,
      totalDaysCount: 7,
      isDemoMode: true,
    );
  }

  static InsightsState _buildEmptyState(
    double targetCal,
    double targetProtein,
    double targetCarbs,
    double targetFat,
  ) {
    final now = DateTime.now();

    final List<DailyCalorieData> days = [];
    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: 6 - i));
      days.add(
        DailyCalorieData(
          dayLabel: _getDayLabel(date),
          dayNumber: date.day,
          dayInitial: _getDayInitial(date),
          calories: 0,
          targetCalories: targetCal,
          date: date,
          isToday: i == 6,
          isLogged: false,
        ),
      );
    }

    return InsightsState(
      period: InsightsPeriod.week,
      isEmpty: true,
      averageCalories: 0,
      targetCalories: targetCal,
      calorieHistory: days,
      protein: MacroInsightItem(
        label: 'dashboard.protein'.tr(),
        currentG: 0,
        targetG: targetProtein,
        color: AppColors.protein,
        statusLabel: 'insights.statusNoData'.tr(),
      ),
      carbs: MacroInsightItem(
        label: 'dashboard.carbs'.tr(),
        currentG: 0,
        targetG: targetCarbs,
        color: AppColors.carbs,
        statusLabel: 'insights.statusNoData'.tr(),
      ),
      fat: MacroInsightItem(
        label: 'dashboard.fat'.tr(),
        currentG: 0,
        targetG: targetFat,
        color: AppColors.fat,
        statusLabel: 'insights.statusNoData'.tr(),
      ),
      smartInsights: const [],
      loggedDaysCount: 0,
      totalDaysCount: 7,
      isDemoMode: false,
    );
  }
}
