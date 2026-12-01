import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/subscription_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../dashboard/providers/profile_provider.dart';
import 'providers/entitlement_provider.dart';
import 'widgets/free_vs_premium_table.dart';

/// Calora Pro membership & subscription screen.
///
/// Reproduces the tactile fluid-wave deck aesthetic with authentic Calora
/// copy, high-contrast typography, light & dark palette adaptation, honest
/// store billing status reporting, and a modal sheet for plan comparison
/// and debug QA preview.
class PremiumPaywallScreen extends ConsumerStatefulWidget {
  const PremiumPaywallScreen({super.key});

  /// Pushes the membership screen with a smooth vertical sheet transition.
  static Future<void> show(BuildContext context) {
    HapticFeedback.selectionClick();
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, secondaryAnimation) =>
            const PremiumPaywallScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.0, 1.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              ),
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  ConsumerState<PremiumPaywallScreen> createState() =>
      _PremiumPaywallScreenState();
}

class _PremiumPaywallScreenState extends ConsumerState<PremiumPaywallScreen>
    with SingleTickerProviderStateMixin {
  static const _deckDuration = Duration(milliseconds: 480);
  static const _deckEasing = Cubic(0.32, 0.72, 0.0, 1.0);

  SubscriptionPlan _selectedPlan = SubscriptionPlan.yearly;
  bool _startFreeTrial = true;
  bool _isBusy = false;

  late final AnimationController _deckController;
  late final CurvedAnimation _deckCurve;
  late Tween<double> _wave1Tween;
  late Tween<double> _wave2Tween;
  late Tween<double> _heightTween;

  @override
  void initState() {
    super.initState();
    _deckController = AnimationController(
      vsync: this,
      duration: _deckDuration,
    );
    _deckCurve = CurvedAnimation(
      parent: _deckController,
      curve: _deckEasing,
    );
    final initial = _metricsFor(_selectedPlan);
    _wave1Tween = Tween<double>(begin: initial.monthlyTop, end: initial.monthlyTop);
    _wave2Tween = Tween<double>(begin: initial.yearlyTop, end: initial.yearlyTop);
    _heightTween = Tween<double>(begin: initial.deckHeight, end: initial.deckHeight);
  }

  @override
  void dispose() {
    _deckCurve.dispose();
    _deckController.dispose();
    super.dispose();
  }

  ({
    double monthlyTop,
    double yearlyTop,
    double deckHeight,
  }) _metricsFor(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.weekly:
        // Weekly expanded cleanly for 3 checklist items, Monthly & Yearly stacked below
        return (monthlyTop: 214.0, yearlyTop: 300.0, deckHeight: 446.0);
      case SubscriptionPlan.monthly:
        // Monthly expanded cleanly for 4 checklist items
        return (monthlyTop: 86.0, yearlyTop: 322.0, deckHeight: 468.0);
      case SubscriptionPlan.yearly:
        // Default: Weekly & Monthly show 86px tabs, Yearly shows 326px card with 7 items
        return (monthlyTop: 86.0, yearlyTop: 172.0, deckHeight: 498.0);
    }
  }

  void _selectPlan(SubscriptionPlan plan) {
    if (_selectedPlan == plan) return;
    HapticFeedback.mediumImpact();

    final currentWave1 = _wave1Tween.evaluate(_deckCurve);
    final currentWave2 = _wave2Tween.evaluate(_deckCurve);
    final currentHeight = _heightTween.evaluate(_deckCurve);
    final target = _metricsFor(plan);

    setState(() {
      _selectedPlan = plan;
      _wave1Tween = Tween<double>(begin: currentWave1, end: target.monthlyTop);
      _wave2Tween = Tween<double>(begin: currentWave2, end: target.yearlyTop);
      _heightTween = Tween<double>(begin: currentHeight, end: target.deckHeight);
    });
    _deckController.forward(from: 0.0);
  }

  Future<void> _handlePurchase() async {
    if (_isBusy) return;
    HapticFeedback.mediumImpact();
    setState(() => _isBusy = true);

    try {
      final result = await ref.read(subscriptionServiceProvider).purchasePlan(
            _selectedPlan,
            withTrial: _startFreeTrial,
          );
      if (!mounted) return;

      switch (result.status) {
        case SubscriptionPurchaseStatus.purchased:
        case SubscriptionPurchaseStatus.restored:
          await ref.read(quotaProvider.notifier).refresh();
          if (!mounted) return;
          _showStatusSnack('premium.proActivatedSuccess'.tr());
          Navigator.of(context).maybePop();
          break;
        case SubscriptionPurchaseStatus.providerNotConfigured:
          _showBillingNotConfiguredDialog();
          break;
        case SubscriptionPurchaseStatus.cancelled:
          break;
        case SubscriptionPurchaseStatus.error:
          _showStatusSnack(
            result.message ?? 'premium.purchaseErrorGeneric'.tr(),
          );
          break;
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleRestore() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    setState(() => _isBusy = true);

    try {
      final result =
          await ref.read(subscriptionServiceProvider).restorePurchases();
      if (!mounted) return;

      if (result.status == SubscriptionPurchaseStatus.restored) {
        await ref.read(quotaProvider.notifier).refresh();
        if (!mounted) return;
        _showStatusSnack('premium.restoreSuccess'.tr());
      } else if (result.status ==
          SubscriptionPurchaseStatus.providerNotConfigured) {
        _showBillingNotConfiguredDialog();
      } else {
        _showStatusSnack(result.message ?? 'premium.restoreEmpty'.tr());
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showStatusSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF141713),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }

  void _showBillingNotConfiguredDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.payments_outlined,
                size: 18,
                color: Color(0xFF0F1410),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'premium.billingPendingTitle'.tr(),
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'premium.billingPendingBody'.tr(),
          style: GoogleFonts.inter(
            fontSize: 13.5,
            height: 1.45,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: const Color(0xFF0F1410),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            child: Text(
              'premium.understood'.tr(),
              style: GoogleFonts.inter(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _openPlanDetailsSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final isPremium = ref.watch(quotaProvider).isPremium;
        final textSecondary =
            isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkBg : AppColors.lightBg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl + MediaQuery.paddingOf(sheetCtx).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FreeVsPremiumComparisonCard(isDark: isDark),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'premium.termsNotice'.tr(),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: textSecondary,
                    height: 1.45,
                  ),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: AppSpacing.md),
                  _DevSimulationCard(
                    isDark: isDark,
                    isPremium: isPremium,
                    isBusy: _isBusy,
                    onToggle: (val) async {
                      Navigator.of(sheetCtx).pop();
                      await _toggleSimulatedPremium(val);
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggleSimulatedPremium(bool targetPremium) async {
    HapticFeedback.mediumImpact();
    setState(() => _isBusy = true);
    try {
      ref.read(userProfileProvider.notifier).update(
            (p) => p.copyWith(isPremium: targetPremium),
          );
      await DevPremiumSimulator.setSimulatedPremium(isPremium: targetPremium);
      await ref.read(quotaProvider.notifier).refresh();
      if (!mounted) return;
      _showStatusSnack(
        targetPremium
            ? 'premium.devSimEnabled'.tr()
            : 'premium.devSimDisabled'.tr(),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quotaState = ref.watch(quotaProvider);
    final isPremium = quotaState.isPremium;

    final textPrimary =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF0F1410);
    final footerTextColor =
        isDark ? const Color(0xFFB4BDB3) : const Color(0xFF334131);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF131D11),
                    Color(0xFF0F1410),
                    Color(0xFF0B0E0C),
                  ],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFAFCF3),
                    Color(0xFFECFAAD),
                    Color(0xFFF5FBE4),
                  ],
                  stops: [0.0, 0.36, 1.0],
                ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              children: [
                // 1. Minimal Navigation Bar (< Back + "Get Unlimited Access")
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 58),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          button: true,
                          label: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(context).maybePop();
                            },
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkSurface
                                    : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : const Color(0xFFE7EDE3),
                                ),
                              ),
                              child: Icon(
                                Icons.chevron_left_rounded,
                                size: 22,
                                color: textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 56),
                        child: Text(
                          'premium.accessTitle'.tr(),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                            height: 1.18,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 2. Interactive Stacked-Folder Subscription Deck
                _buildFluidWaveDeck(isDark),

                const SizedBox(height: 18),

                // 3. 7-Day Free Trial Capsule
                _buildFreeTrialRow(isDark),

                const SizedBox(height: 14),

                // 4. Primary Action Capsule
                _buildBottomCTA(isDark, isPremium),

                const SizedBox(height: 10),

                // 5. Minimal Secondary Actions (Restore · Compare Plans)
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: _isBusy ? null : _handleRestore,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        'premium.restorePurchase'.tr(),
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: footerTextColor,
                        ),
                      ),
                    ),
                    Text(
                      '·',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: footerTextColor,
                      ),
                    ),
                    TextButton(
                      onPressed: _openPlanDetailsSheet,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        'premium.comparePlans'.tr(),
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: footerTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Stacked Folder Subscription Deck ──────────────────────────────────────

  static const _weeklyLime = Color(0xFFB3FA1C);
  static const _yearlyPastelLime = Color(0xFFE2FF84);
  static const _folderCornerRadius = 30.0;
  static const _folderTabDrop = 30.0;

  double _delayedRevealProgress(double openRatio) {
    // Keep checklist hidden until the folder space widens past 52%, and fade
    // out quickly while collapsing so text never collides with shrinking cards.
    final normalized = ((openRatio - 0.52) / 0.48).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(normalized);
  }

  Widget _buildFluidWaveDeck(bool isDark) {
    final monthlySurface = isDark ? AppColors.darkSurface : Colors.white;
    const yearlySurface = Color(0xFF141713);

    return AnimatedBuilder(
      animation: _deckCurve,
      builder: (context, _) {
        final monthlyTop = _wave1Tween.evaluate(_deckCurve);
        final yearlyTop = _wave2Tween.evaluate(_deckCurve);
        final deckHeight = _heightTween.evaluate(_deckCurve);

        final weeklyOpenRatio =
            ((monthlyTop - 86.0) / (214.0 - 86.0)).clamp(0.0, 1.0);
        final monthlyOpenRatio =
            (((yearlyTop - monthlyTop) - 86.0) / (236.0 - 86.0))
                .clamp(0.0, 1.0);
        final yearlyOpenRatio =
            (((deckHeight - yearlyTop) - 146.0) / (326.0 - 146.0))
                .clamp(0.0, 1.0);

        // Weekly & Monthly extend 60px (tabDrop + cornerRadius) below the next
        // folder's top edge so their right border meets the next card's top-right
        // rounded corner tangentially without leaving a gap or overhang.
        final weeklyHeight = monthlyTop + _folderTabDrop + _folderCornerRadius;
        final monthlyHeight =
            (yearlyTop - monthlyTop) + _folderTabDrop + _folderCornerRadius;
        final yearlyHeight = deckHeight - yearlyTop;

        return SizedBox(
          height: deckHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Backmost: Weekly Lime Folder
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: weeklyHeight,
                child: _buildFolderCardShell(
                  surfaceColor: _weeklyLime,
                  roundBottom: false,
                  shadowColor: isDark
                      ? null
                      : const Color(0xFF0F1410).withValues(alpha: 0.06),
                  shadowBlur: 18,
                  shadowOffset: const Offset(0, 4),
                  child: _buildWeeklySection(openRatio: weeklyOpenRatio),
                ),
              ),
              // Middle: Monthly White/Dark Folder
              Positioned(
                top: monthlyTop,
                left: 0,
                right: 0,
                height: monthlyHeight,
                child: _buildFolderCardShell(
                  surfaceColor: monthlySurface,
                  roundBottom: false,
                  shadowColor: isDark
                      ? Colors.black.withValues(alpha: 0.25)
                      : const Color(0xFF0F1410).withValues(alpha: 0.07),
                  shadowBlur: 10,
                  shadowOffset: const Offset(0, -2),
                  child: _buildMonthlySection(
                    isDark: isDark,
                    openRatio: monthlyOpenRatio,
                  ),
                ),
              ),
              // Frontmost: Yearly Dark Folder (rounded bottom corners)
              Positioned(
                top: yearlyTop,
                left: 0,
                right: 0,
                height: yearlyHeight,
                child: _buildFolderCardShell(
                  surfaceColor: yearlySurface,
                  roundBottom: true,
                  shadowColor: isDark
                      ? Colors.black.withValues(alpha: 0.35)
                      : const Color(0xFF0F1410).withValues(alpha: 0.12),
                  shadowBlur: 14,
                  shadowOffset: const Offset(0, -2),
                  child: _buildYearlySection(openRatio: yearlyOpenRatio),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFolderCardShell({
    required Color surfaceColor,
    required bool roundBottom,
    required Color? shadowColor,
    required double shadowBlur,
    required Offset shadowOffset,
    required Widget child,
  }) {
    final clipper = _FolderCardClipper(
      tabDrop: _folderTabDrop,
      cornerRadius: _folderCornerRadius,
      roundBottom: roundBottom,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (shadowColor != null)
          CustomPaint(
            painter: _FolderCardShadowPainter(
              clipper: clipper,
              shadowColor: shadowColor,
              blurSigma: shadowBlur * 0.5,
              offset: shadowOffset,
            ),
          ),
        ClipPath(
          clipper: clipper,
          child: ColoredBox(
            color: surfaceColor,
            child: child,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklySection({required double openRatio}) {
    const darkInk = Color(0xFF141713);
    final reveal = _delayedRevealProgress(openRatio);
    final weeklyItems = [
      'premium.benefitUnlimitedScans'.tr(),
      'premium.benefitUnlimitedCoach'.tr(),
      'premium.benefitMacroBreakdown'.tr(),
    ];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectPlan(SubscriptionPlan.weekly),
      child: Stack(
        children: [
          Positioned(
            top: 16,
            left: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'premium.planWeekly'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: darkInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'premium.priceWeekly'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: darkInk,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 50,
            right: 20,
            child: _buildChooseButton(
              plan: SubscriptionPlan.weekly,
              isDarkCard: false,
            ),
          ),
          if (reveal > 0.005)
            Positioned(
              top: 100,
              left: 24,
              right: 24,
              child: _buildStaggeredChecklist(
                items: weeklyItems,
                reveal: reveal,
                checkBgColor: Colors.white,
                checkIconColor: darkInk,
                textColor: darkInk,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMonthlySection({
    required bool isDark,
    required double openRatio,
  }) {
    final primaryInk =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF141713);
    final saveColor = isDark ? _yearlyPastelLime : const Color(0xFF2E6319);
    final reveal = _delayedRevealProgress(openRatio);
    final monthlyItems = [
      'premium.benefitUnlimitedScans'.tr(),
      'premium.benefitUnlimitedCoach'.tr(),
      'premium.benefitMacroBreakdown'.tr(),
      'premium.benefitHistory'.tr(),
    ];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectPlan(SubscriptionPlan.monthly),
      child: Stack(
        children: [
          Positioned(
            top: 16,
            left: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'premium.planMonthly'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: primaryInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'premium.priceMonthly'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: primaryInk,
                    letterSpacing: -0.5,
                  ),
                ),
                if (reveal > 0.005) ...[
                  const SizedBox(height: 3),
                  Opacity(
                    opacity: reveal,
                    child: Text(
                      'premium.save25'.tr(),
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: saveColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            top: 50,
            right: 20,
            child: _buildChooseButton(
              plan: SubscriptionPlan.monthly,
              isDarkCard: isDark,
            ),
          ),
          if (reveal > 0.005)
            Positioned(
              top: 106,
              left: 24,
              right: 24,
              child: _buildStaggeredChecklist(
                items: monthlyItems,
                reveal: reveal,
                checkBgColor: _weeklyLime,
                checkIconColor: const Color(0xFF141713),
                textColor: primaryInk,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildYearlySection({required double openRatio}) {
    const checkBg = _yearlyPastelLime;
    const checkIcon = Color(0xFF141713);
    final reveal = _delayedRevealProgress(openRatio);
    final yearlyItems = [
      'premium.benefitUnlimitedScans'.tr(),
      'premium.benefitUnlimitedCoach'.tr(),
      'premium.benefitMacroBreakdown'.tr(),
      'premium.benefitHistory'.tr(),
      'premium.benefitTargets'.tr(),
      'premium.benefitHabitAnalytics'.tr(),
      'premium.benefitPriority'.tr(),
    ];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectPlan(SubscriptionPlan.yearly),
      child: Stack(
        children: [
          Positioned(
            top: 16,
            left: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'premium.planYearly'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFFB4BDB3),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'premium.priceYearly'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'premium.save48'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _yearlyPastelLime,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 50,
            right: 20,
            child: _buildChooseButton(
              plan: SubscriptionPlan.yearly,
              isDarkCard: true,
            ),
          ),
          if (reveal > 0.005)
            Positioned(
              top: 106,
              left: 24,
              right: 24,
              child: _buildStaggeredChecklist(
                items: yearlyItems,
                reveal: reveal,
                checkBgColor: checkBg,
                checkIconColor: checkIcon,
                textColor: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStaggeredChecklist({
    required List<String> items,
    required double reveal,
    required Color checkBgColor,
    required Color checkIconColor,
    required Color textColor,
  }) {
    final count = items.length;
    return Column(
      children: [
        for (int i = 0; i < count; i++) ...[
          Builder(
            builder: (context) {
              // Subtle waterfall stagger across rows once card space is open.
              final start = (i * 0.055).clamp(0.0, 0.35);
              final itemT = ((reveal - start) / (1.0 - start)).clamp(0.0, 1.0);
              final eased = Curves.easeOutCubic.transform(itemT);
              return Opacity(
                opacity: eased,
                child: Transform.translate(
                  offset: Offset(0.0, (1.0 - eased) * 7.0),
                  child: _buildCheckItem(
                    text: items[i],
                    checkBgColor: checkBgColor,
                    checkIconColor: checkIconColor,
                    textColor: textColor,
                  ),
                ),
              );
            },
          ),
          if (i < count - 1) const SizedBox(height: 11),
        ],
      ],
    );
  }

  Widget _buildChooseButton({
    required SubscriptionPlan plan,
    required bool isDarkCard,
  }) {
    final isSelected = _selectedPlan == plan;
    final isWeeklySelected = plan == SubscriptionPlan.weekly && isSelected;

    final Color bgColor;
    final Color fgColor;
    Border? border;

    if (isWeeklySelected) {
      // Dark pill against the lime Weekly folder so active selection stays unmistakable.
      bgColor = const Color(0xFF141713);
      fgColor = Colors.white;
    } else if (isSelected && plan == SubscriptionPlan.yearly) {
      bgColor = _yearlyPastelLime;
      fgColor = const Color(0xFF0F1410);
    } else if (isSelected) {
      bgColor = _weeklyLime;
      fgColor = const Color(0xFF0F1410);
    } else if (isDarkCard) {
      bgColor = AppColors.darkSurfaceAlt;
      fgColor = Colors.white;
      border = Border.all(color: AppColors.darkBorder, width: 1);
    } else {
      bgColor = Colors.white;
      fgColor = const Color(0xFF0F1410);
      border = plan == SubscriptionPlan.monthly
          ? Border.all(color: const Color(0xFFE7EDE3), width: 1)
          : null;
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${plan.name} ${isSelected ? 'selected' : 'choose'}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectPlan(plan),
        child: SizedBox(
          height: 44,
          child: Center(
            child: AnimatedScale(
              scale: isSelected ? 1.0 : 0.98,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 102,
                height: 38,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(19),
                  border: border,
                ),
                alignment: Alignment.center,
                child: Text(
                  'premium.choosePlan'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckItem({
    required String text,
    required Color checkBgColor,
    required Color checkIconColor,
    required Color textColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: checkBgColor,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.check_rounded,
            size: 12,
            color: checkIconColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12.8,
              fontWeight: FontWeight.w500,
              color: textColor,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFreeTrialRow(bool isDark) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFEAEFEA),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'premium.freeTrialToggle'.tr(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : const Color(0xFF141713),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Transform.scale(
            scale: 0.9,
            child: CupertinoSwitch(
              value: _startFreeTrial,
              activeTrackColor: _weeklyLime,
              onChanged: (val) {
                HapticFeedback.selectionClick();
                setState(() => _startFreeTrial = val);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomCTA(bool isDark, bool isPremium) {
    final String label = isPremium
        ? 'premium.proAlreadyActiveCta'.tr()
        : (_startFreeTrial
            ? 'premium.startTrialCta'.tr()
            : 'premium.subscribeCta'.tr());

    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isBusy || isPremium ? null : _handlePurchase,
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? AppColors.accent : const Color(0xFF141713),
          foregroundColor: isDark ? const Color(0xFF0F1410) : Colors.white,
          disabledBackgroundColor:
              (isDark ? AppColors.accent : const Color(0xFF141713))
                  .withValues(alpha: 0.45),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(27),
          ),
        ),
        child: _isBusy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              )
            : Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
      ),
    );
  }
}

class _DevSimulationCard extends StatelessWidget {
  const _DevSimulationCard({
    required this.isDark,
    required this.isPremium,
    required this.isBusy,
    required this.onToggle,
  });

  final bool isDark;
  final bool isPremium;
  final bool isBusy;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: AppColors.lavender.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.science_outlined,
            size: 18,
            color: AppColors.lavender,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'premium.devSimLabel'.tr(),
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ),
          CupertinoSwitch(
            value: isPremium,
            activeTrackColor: AppColors.lavender,
            onChanged: isBusy ? null : onToggle,
          ),
        ],
      ),
    );
  }
}

class _FolderCardClipper extends CustomClipper<Path> {
  final double tabDrop;
  final double cornerRadius;
  final bool roundBottom;

  const _FolderCardClipper({
    required this.tabDrop,
    required this.cornerRadius,
    required this.roundBottom,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    final r = cornerRadius;
    final startX = w * (106.0 / 362.0);
    final endX = w * (188.0 / 362.0);
    final c1X = w * (144.0 / 362.0);
    final c2X = w * (150.0 / 362.0);

    path.moveTo(0, r);
    path.arcToPoint(Offset(r, 0), radius: Radius.circular(r));
    path.lineTo(startX, 0);
    path.cubicTo(
      c1X,
      0,
      c2X,
      tabDrop,
      endX,
      tabDrop,
    );
    path.lineTo(w - r, tabDrop);
    path.arcToPoint(Offset(w, tabDrop + r), radius: Radius.circular(r));

    if (roundBottom) {
      path.lineTo(w, h - r);
      path.arcToPoint(Offset(w - r, h), radius: Radius.circular(r));
      path.lineTo(r, h);
      path.arcToPoint(Offset(0, h - r), radius: Radius.circular(r));
    } else {
      path.lineTo(w, h);
      path.lineTo(0, h);
    }

    path.lineTo(0, r);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _FolderCardClipper oldClipper) {
    return oldClipper.tabDrop != tabDrop ||
        oldClipper.cornerRadius != cornerRadius ||
        oldClipper.roundBottom != roundBottom;
  }
}

class _FolderCardShadowPainter extends CustomPainter {
  final _FolderCardClipper clipper;
  final Color shadowColor;
  final double blurSigma;
  final Offset offset;

  const _FolderCardShadowPainter({
    required this.clipper,
    required this.shadowColor,
    required this.blurSigma,
    required this.offset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = clipper.getClip(size).shift(offset);
    final paint = Paint()
      ..color = shadowColor
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FolderCardShadowPainter oldDelegate) {
    return oldDelegate.shadowColor != shadowColor ||
        oldDelegate.blurSigma != blurSigma ||
        oldDelegate.offset != offset;
  }
}
