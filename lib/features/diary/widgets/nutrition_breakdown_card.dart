import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';

/// Shared Calora nutrition breakdown widgets aligned strictly with `design.md`:
/// - Calorie Hero Card (`AppRadius.lg` 22px)
/// - 3-Column Macro Grid (`AppColors.protein`, `AppColors.carbs`, `AppColors.fat`)
/// - Compact macro chip row (`P`, `C`, `F`)
class CaloraNutritionHeroCard extends StatelessWidget {
  const CaloraNutritionHeroCard({
    super.key,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.isDark,
    this.servingSubtitle,
  });

  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final bool isDark;
  final String? servingSubtitle;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final surfaceAlt =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final pKcal = (proteinG * 4).clamp(0.0, double.infinity);
    final cKcal = (carbsG * 4).clamp(0.0, double.infinity);
    final fKcal = (fatG * 9).clamp(0.0, double.infinity);
    final totalMacroKcal = pKcal + cKcal + fKcal;

    final pShare = totalMacroKcal > 0 ? pKcal / totalMacroKcal : 0.34;
    final cShare = totalMacroKcal > 0 ? cKcal / totalMacroKcal : 0.33;
    final fShare = totalMacroKcal > 0 ? fKcal / totalMacroKcal : 0.33;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Calorie Hero Card (design.md Section 5.2)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: AppShadows.card(isDark),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'TOTAL ENERGY',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: textSecondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                  if (servingSubtitle != null && servingSubtitle!.isNotEmpty)
                    Flexible(
                      child: Text(
                        servingSubtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$calories',
                    style: GoogleFonts.inter(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      letterSpacing: -0.8,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'kcal',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.accent
                          : const Color(0xFF2E6319),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // 3-segment macro energy distribution bar
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: SizedBox(
                  height: 6,
                  child: Row(
                    children: [
                      Expanded(
                        flex: (pShare * 100).round().clamp(4, 92),
                        child: Container(color: AppColors.protein),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: (cShare * 100).round().clamp(4, 92),
                        child: Container(color: AppColors.carbs),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: (fShare * 100).round().clamp(4, 92),
                        child: Container(color: AppColors.fat),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 3-Column Macro Grid (design.md Section 5.3)
        Row(
          children: [
            Expanded(
              child: _MacroGridCard(
                label: 'PROTEIN',
                grams: proteinG,
                share: pShare,
                color: AppColors.protein,
                surfaceColor: surfaceColor,
                trackColor: surfaceAlt,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MacroGridCard(
                label: 'CARBS',
                grams: carbsG,
                share: cShare,
                color: AppColors.carbs,
                surfaceColor: surfaceColor,
                trackColor: surfaceAlt,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MacroGridCard(
                label: 'FAT',
                grams: fatG,
                share: fShare,
                color: AppColors.fat,
                surfaceColor: surfaceColor,
                trackColor: surfaceAlt,
                borderColor: borderColor,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                isDark: isDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MacroGridCard extends StatelessWidget {
  const _MacroGridCard({
    required this.label,
    required this.grams,
    required this.share,
    required this.color,
    required this.surfaceColor,
    required this.trackColor,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.isDark,
  });

  final String label;
  final double grams;
  final double share;
  final Color color;
  final Color surfaceColor;
  final Color trackColor;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final valueStr =
        grams.toStringAsFixed(grams.truncateToDouble() == grams ? 0 : 1);
    final pct = (share * 100).round();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: AppShadows.card(isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${valueStr}g',
            style: GoogleFonts.inter(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$pct% kcal',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: share.clamp(0.06, 1.0),
              minHeight: 4,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact inline macro pill matching `design.md` Food Card row chips.
class CaloraMacroChip extends StatelessWidget {
  const CaloraMacroChip({
    super.key,
    required this.label,
    required this.grams,
    required this.color,
    required this.isDark,
  });

  final String label;
  final double grams;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final valueStr =
        grams.toStringAsFixed(grams.truncateToDouble() == grams ? 0 : 1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            '${valueStr}g',
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.92),
            ),
          ),
        ],
      ),
    );
  }
}
