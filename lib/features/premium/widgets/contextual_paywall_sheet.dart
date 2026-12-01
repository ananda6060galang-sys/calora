import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/ai_quota.dart';
import '../premium_paywall_screen.dart';
import 'usage_quota_badge.dart';

/// Contextual upgrade prompt variants triggered by user intent.
enum ContextualPaywallType {
  aiScannerLimit,
  aiInsightsLimit,
  premiumFeature,
}

/// Friendly, Duolingo-inspired, unmistakably Calora contextual paywall sheet.
/// Never feels punitive — celebrates progress and invites the user to unlock Pro.
class ContextualPaywallSheet extends StatefulWidget {
  const ContextualPaywallSheet({
    super.key,
    required this.type,
    this.quota,
    this.onExplorePremium,
  });

  final ContextualPaywallType type;
  final FeatureQuota? quota;
  final VoidCallback? onExplorePremium;

  static Future<void> show(
    BuildContext context, {
    required ContextualPaywallType type,
    FeatureQuota? quota,
    VoidCallback? onExplorePremium,
  }) {
    HapticFeedback.mediumImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => ContextualPaywallSheet(
        type: type,
        quota: quota,
        onExplorePremium: onExplorePremium ??
            () {
              Navigator.of(sheetCtx).pop();
              PremiumPaywallScreen.show(context);
            },
      ),
    );
  }

  @override
  State<ContextualPaywallSheet> createState() => _ContextualPaywallSheetState();
}

class _ContextualPaywallSheetState extends State<ContextualPaywallSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _scaleAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutBack,
    );
    _fadeAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.darkBg : AppColors.lightSurface;
    final cardSurface = isDark ? AppColors.darkSurface : AppColors.lightSurfaceAlt;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final _ContextualContent content = _resolveContent(widget.type);

    return FadeTransition(
      opacity: _fadeAnim,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.18),
              blurRadius: 32,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Playful Calora Hero Illustration
              ScaleTransition(
                scale: _scaleAnim,
                child: _CaloraContextualIllustration(
                  type: widget.type,
                  isDark: isDark,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Remaining usage pill (when relevant)
              if (widget.quota != null) ...[
                UsageQuotaBadge(
                  quota: widget.quota!,
                  isDark: isDark,
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // Expressive Headline
              Text(
                content.headline,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                  letterSpacing: -0.5,
                  height: 1.18,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Encouraging Body Copy
              Text(
                content.body,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Concise Premium Benefit Preview Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: cardSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < content.benefits.length; i++) ...[
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: Color(0xFF0F1410),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              content.benefits[i],
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (i < content.benefits.length - 1)
                        const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Prominent Calora Lime CTA (dark text on lime!)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    if (widget.onExplorePremium != null) {
                      widget.onExplorePremium!();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: const Color(0xFF0F1410),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  child: Text(
                    content.ctaLabel,
                    style: GoogleFonts.inter(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F1410),
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Friendly Secondary Dismiss Action
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).pop();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  child: Text(
                    content.secondaryLabel,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _ContextualContent _resolveContent(ContextualPaywallType type) {
    switch (type) {
      case ContextualPaywallType.aiScannerLimit:
        return _ContextualContent(
          headline: 'premium.ctxScanHeadline'.tr(),
          body: 'premium.ctxScanBody'.tr(),
          ctaLabel: 'premium.ctxScanCta'.tr(),
          secondaryLabel: 'premium.maybeLater'.tr(),
          benefits: [
            'premium.ctxScanBenefit1'.tr(),
            'premium.ctxScanBenefit2'.tr(),
            'premium.ctxScanBenefit3'.tr(),
          ],
        );
      case ContextualPaywallType.aiInsightsLimit:
        return _ContextualContent(
          headline: 'premium.ctxInsightsHeadline'.tr(),
          body: 'premium.ctxInsightsBody'.tr(),
          ctaLabel: 'premium.ctxInsightsCta'.tr(),
          secondaryLabel: 'premium.maybeLater'.tr(),
          benefits: [
            'premium.ctxInsightsBenefit1'.tr(),
            'premium.ctxInsightsBenefit2'.tr(),
            'premium.ctxInsightsBenefit3'.tr(),
          ],
        );
      case ContextualPaywallType.premiumFeature:
        return _ContextualContent(
          headline: 'premium.ctxFeatureHeadline'.tr(),
          body: 'premium.ctxFeatureBody'.tr(),
          ctaLabel: 'premium.ctxFeatureCta'.tr(),
          secondaryLabel: 'premium.notNow'.tr(),
          benefits: [
            'premium.ctxScanBenefit1'.tr(),
            'premium.ctxInsightsBenefit1'.tr(),
            'premium.ctxFeatureBenefit3'.tr(),
          ],
        );
    }
  }
}

class _ContextualContent {
  const _ContextualContent({
    required this.headline,
    required this.body,
    required this.ctaLabel,
    required this.secondaryLabel,
    required this.benefits,
  });

  final String headline;
  final String body;
  final String ctaLabel;
  final String secondaryLabel;
  final List<String> benefits;
}

/// Bespoke geometric Calora illustration (no external mascot assets).
class _CaloraContextualIllustration extends StatelessWidget {
  const _CaloraContextualIllustration({
    required this.type,
    required this.isDark,
  });

  final ContextualPaywallType type;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final IconData mainIcon;
    final Color badgeAccent;

    switch (type) {
      case ContextualPaywallType.aiScannerLimit:
        mainIcon = Icons.center_focus_strong_rounded;
        badgeAccent = AppColors.accent;
        break;
      case ContextualPaywallType.aiInsightsLimit:
        mainIcon = Icons.auto_graph_rounded;
        badgeAccent = AppColors.lavender;
        break;
      case ContextualPaywallType.premiumFeature:
        mainIcon = Icons.workspace_premium_rounded;
        badgeAccent = AppColors.accent;
        break;
    }

    return SizedBox(
      width: 128,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(128, 112),
            painter: _BotanicalOrbPainter(
              accentColor: badgeAccent,
              isDark: isDark,
            ),
          ),
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF172217) : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: badgeAccent,
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: badgeAccent.withValues(alpha: 0.32),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              mainIcon,
              size: 32,
              color: isDark ? badgeAccent : const Color(0xFF17382B),
            ),
          ),
          Positioned(
            top: 10,
            right: 14,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark ? AppColors.darkBg : Colors.white,
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                size: 16,
                color: Color(0xFF0F1410),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotanicalOrbPainter extends CustomPainter {
  const _BotanicalOrbPainter({
    required this.accentColor,
    required this.isDark,
  });

  final Color accentColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final glowPaint = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.16 : 0.24)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 48, glowPaint);

    final ringPaint = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.28 : 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, 52, ringPaint);

    // Subtle orbiting sparkles
    final dotPaint = Paint()
      ..color = AppColors.lavender.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      center + Offset(-48 * math.cos(0.4), -32 * math.sin(0.4)),
      4.5,
      dotPaint,
    );
    canvas.drawCircle(
      center + Offset(48 * math.cos(0.6), 34 * math.sin(0.6)),
      3.5,
      Paint()..color = AppColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant _BotanicalOrbPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor || oldDelegate.isDark != isDark;
  }
}
