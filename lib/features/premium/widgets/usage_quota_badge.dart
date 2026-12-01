import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/ai_quota.dart';

/// Compact, non-intrusive Free-tier usage indicator with animated progress bar.
/// Hidden automatically for Premium users unless [showProBadge] is enabled.
class UsageQuotaBadge extends StatelessWidget {
  const UsageQuotaBadge({
    super.key,
    required this.quota,
    required this.isDark,
    this.onDarkCameraOverlay = false,
    this.showProBadge = false,
    this.onUpgradeTap,
  });

  final FeatureQuota quota;
  final bool isDark;
  final bool onDarkCameraOverlay;
  final bool showProBadge;
  final VoidCallback? onUpgradeTap;

  @override
  Widget build(BuildContext context) {
    if (quota.isPremium) {
      if (!showProBadge) return const SizedBox.shrink();
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bolt_rounded,
              size: 14,
              color: Color(0xFF0F1410),
            ),
            const SizedBox(width: 4),
            Text(
              'premium.proUnlimitedBadge'.tr(),
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F1410),
              ),
            ),
          ],
        ),
      );
    }

    final isExhausted = quota.isExhausted;
    final isAlmost = quota.isAlmostExhausted;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final Color progressColor;
    final Color trackColor;

    if (onDarkCameraOverlay) {
      bgColor = Colors.black.withValues(alpha: 0.65);
      borderColor = isExhausted
          ? AppColors.warning.withValues(alpha: 0.65)
          : Colors.white.withValues(alpha: 0.16);
      textColor = Colors.white;
      progressColor = isExhausted ? AppColors.warning : AppColors.accent;
      trackColor = Colors.white.withValues(alpha: 0.18);
    } else {
      bgColor = isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
      borderColor = isExhausted
          ? AppColors.warning.withValues(alpha: 0.55)
          : (isDark ? AppColors.darkBorder : AppColors.lightBorder);
      textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
      progressColor = isExhausted
          ? AppColors.warning
          : (isDark ? AppColors.accent : const Color(0xFF17382B));
      trackColor = isDark
          ? Colors.white.withValues(alpha: 0.1)
          : Colors.black.withValues(alpha: 0.08);
    }

    final String label;
    if (quota.feature == AiFeature.scanFood) {
      label = isExhausted
          ? 'premium.quotaScansExhausted'.tr()
          : 'premium.quotaScansUsed'.tr(
              namedArgs: {
                'used': '${quota.used}',
                'limit': '${quota.limit}',
              },
            );
    } else {
      label = isExhausted
          ? 'premium.quotaInsightsExhausted'.tr()
          : 'premium.quotaInsightsRemaining'.tr(
              namedArgs: {'remaining': '${quota.remaining}'},
            );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onUpgradeTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isExhausted
                    ? Icons.lock_clock_rounded
                    : (isAlmost
                        ? Icons.auto_awesome_rounded
                        : Icons.auto_awesome_outlined),
                size: 14,
                color: progressColor,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 38,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(begin: 0, end: quota.progress),
                    builder: (_, val, _) => LinearProgressIndicator(
                      value: val,
                      minHeight: 5,
                      backgroundColor: trackColor,
                      valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    ),
                  ),
                ),
              ),
              if (onUpgradeTap != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 15,
                  color: progressColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
