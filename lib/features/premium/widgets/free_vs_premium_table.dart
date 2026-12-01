import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Free vs Calora Pro comparison reflecting the approved feature policy:
/// Core tracking stays Free; AI Scanner & AI Coach expand cleanly with Pro.
class FreeVsPremiumComparisonCard extends StatelessWidget {
  const FreeVsPremiumComparisonCard({
    super.key,
    required this.isDark,
  });

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final rows = [
      (
        label: 'premium.compFoodDiary'.tr(),
        free: 'premium.compIncluded'.tr(),
        pro: 'premium.compIncluded'.tr(),
        isProHighlight: false,
      ),
      (
        label: 'premium.compFoodSearch'.tr(),
        free: 'premium.compIncluded'.tr(),
        pro: 'premium.compIncluded'.tr(),
        isProHighlight: false,
      ),
      (
        label: 'premium.compBarcodeScanner'.tr(),
        free: 'premium.compIncluded'.tr(),
        pro: 'premium.compIncluded'.tr(),
        isProHighlight: false,
      ),
      (
        label: 'premium.compAiScanner'.tr(),
        free: 'premium.compAiScannerFree'.tr(),
        pro: 'premium.compUnlimited'.tr(),
        isProHighlight: true,
      ),
      (
        label: 'premium.compAiInsights'.tr(),
        free: 'premium.compAiInsightsFree'.tr(),
        pro: 'premium.compUnlimited'.tr(),
        isProHighlight: true,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  'premium.compFeatureHeader'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'premium.compFreeHeader'.tr(),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'PRO',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF0F1410),
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: border),
          for (int i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      rows[i].label,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      rows[i].free,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      rows[i].pro,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: rows[i].isProHighlight
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: rows[i].isProHighlight
                            ? (isDark
                                ? AppColors.accent
                                : const Color(0xFF2D6A00))
                            : textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1) Divider(height: 1, color: border),
          ],
        ],
      ),
    );
  }
}
