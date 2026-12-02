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

/// Minimalist Apple Health / Fitness-inspired contextual limit sheet matching
/// Calora's Notifications & Profile inset card language.
class ContextualPaywallSheet extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBg : const Color(0xFFF9F9F8);
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final dividerColor =
        isDark ? const Color(0xFF283028) : const Color(0xFFEFEFEF);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF1A1A1A);
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF7A7A7A);
    final brandAccent = isDark ? AppColors.accent : const Color(0xFF2E6319);

    final content = _resolveContent(type);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: isDark
            ? Border(top: BorderSide(color: dividerColor, width: 0.8))
            : null,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBorder : const Color(0xFFDCDCDC),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Clean Apple Health-style tonal emblem (no orb glow / sparkles)
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceAlt
                    : const Color(0xFFF1F5EC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? dividerColor
                      : const Color(0xFFE0EAD7),
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                _resolveIcon(type),
                size: 26,
                color: brandAccent,
              ),
            ),
            const SizedBox(height: 14),

            // Quota pill aligned with Notification / Profile pill styling
            if (quota != null) ...[
              UsageQuotaBadge(
                quota: quota!,
                isDark: isDark,
              ),
              const SizedBox(height: 12),
            ],

            // Calm Apple-like headline
            Text(
              content.headline,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: textPrimary,
                letterSpacing: -0.4,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),

            // Concise supporting line
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                content.body,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: textSecondary,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Single unified inset card with hairline dividers (matches Notifications / Profile)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: dividerColor, width: 0.8),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < content.benefits.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: brandAccent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              content.benefits[i],
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < content.benefits.length - 1)
                      Padding(
                        padding: const EdgeInsets.only(left: 46),
                        child: Divider(
                          height: 1,
                          thickness: 0.5,
                          color: dividerColor,
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Primary Pill CTA
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  if (onExplorePremium != null) {
                    onExplorePremium!();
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
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F1410),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Quiet Secondary Dismiss Action
            SizedBox(
              width: double.infinity,
              height: 42,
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
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _resolveIcon(ContextualPaywallType type) {
    switch (type) {
      case ContextualPaywallType.aiScannerLimit:
        return Icons.center_focus_strong_rounded;
      case ContextualPaywallType.aiInsightsLimit:
        return Icons.insights_rounded;
      case ContextualPaywallType.premiumFeature:
        return Icons.workspace_premium_outlined;
    }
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
