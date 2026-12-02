import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/ai_quota.dart';

/// Minimalist tactile quota indicator for Free users.
/// Uses subtle segment pips + tabular remaining count without sparkle/progress slop.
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          'PRO',
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: const Color(0xFF0F1410),
          ),
        ),
      );
    }

    final isExhausted = quota.isExhausted;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final Color activePipColor;
    final Color inactivePipColor;

    if (onDarkCameraOverlay) {
      bgColor = Colors.black.withValues(alpha: 0.46);
      borderColor = isExhausted
          ? AppColors.warning.withValues(alpha: 0.55)
          : Colors.white.withValues(alpha: 0.14);
      textColor = Colors.white.withValues(alpha: 0.94);
      activePipColor = isExhausted ? AppColors.warning : AppColors.accent;
      inactivePipColor = Colors.white.withValues(alpha: 0.22);
    } else {
      // Matches Notification & Profile clean inset pills
      bgColor = isDark ? AppColors.darkSurfaceAlt : const Color(0xFFF4F4F3);
      borderColor = isExhausted
          ? (isDark ? const Color(0xFF423622) : const Color(0xFFE6DCCB))
          : (isDark ? const Color(0xFF283028) : const Color(0xFFE7E7E5));
      textColor = isDark ? AppColors.darkTextPrimary : const Color(0xFF1A1A1A);
      activePipColor = isExhausted
          ? AppColors.warning
          : (isDark ? AppColors.accent : const Color(0xFF2E6319));
      inactivePipColor = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.black.withValues(alpha: 0.12);
    }

    final String label;
    if (quota.feature == AiFeature.scanFood) {
      label = isExhausted
          ? 'premium.quotaScansExhausted'.tr()
          : 'premium.quotaScansRemaining'.tr(
              namedArgs: {
                'remaining': '${quota.remaining}',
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

    final totalPips = quota.limit.clamp(1, 5);
    final activePips = quota.remaining.clamp(0, totalPips);

    final pill = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onUpgradeTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: borderColor, width: 0.7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tactile remaining segments (e.g., 3 clean bars) or single amber dot when exhausted
              if (isExhausted)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: activePipColor,
                    shape: BoxShape.circle,
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(totalPips, (index) {
                    final isFilled = index < activePips;
                    return Padding(
                      padding: EdgeInsets.only(right: index == totalPips - 1 ? 0 : 3),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: totalPips > 1 ? 10 : 7,
                        height: totalPips > 1 ? 4 : 7,
                        decoration: BoxDecoration(
                          color: isFilled ? activePipColor : inactivePipColor,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    );
                  }),
                ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (onDarkCameraOverlay) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: pill,
        ),
      );
    }

    return pill;
  }
}
