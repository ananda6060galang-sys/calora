import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// The atmospheric organic gradient composition occupying the upper portion of the screen.
/// Recreates the reference's exact composition:
/// - Top: Deeper, saturated Calora green (#173B2B / #0E2419)
/// - Middle: Soft transition between green tones with blurred organic forms & subtle lime glow
/// - Lower edge: Soft, misty transition fading seamlessly into the white/neutral content area
/// Atmospheric gradient using Calora's signature lime accent and botanical palette from AGENTS.md.
/// - Light mode: Luminous fresh Calora lime wash (#B8FF3B / #D4FA7E) fading down into lightBg (#FAFAF8)
/// - Dark mode: Deep botanical green (#142416) with subtle lime glow fading into darkBg (#0F1410)
class ScreenBackgroundMesh extends StatelessWidget {
  const ScreenBackgroundMesh({
    super.key,
    this.isDark = false,
    this.height = 460,
  });

  final bool isDark;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? AppColors.darkBg : const Color(0xFFFAF9F6);

    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. BASE FRESH BOTANICAL CALORA GRADIENT (Top-Left to Bottom-Right)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: const Alignment(-0.8, -1.0),
                    end: const Alignment(0.6, 1.0),
                    colors: isDark
                        ? [
                            const Color(0xFF142416),
                            const Color(0xFF1E3822),
                            const Color(0xFF26482D).withValues(alpha: 0.85),
                            const Color(0xFF1A331E).withValues(alpha: 0.35),
                            bgColor.withValues(alpha: 0.0),
                          ]
                        : [
                            const Color(0xFF2E7548), // Fresh crisp leafy green
                            const Color(0xFF45965E), // Lively fresh botanical green
                            const Color(0xFF6EBA80).withValues(alpha: 0.90), // Soft bright leafy green
                            const Color(0xFFA2DCAB).withValues(alpha: 0.50), // Soft pale lime-green mist
                            bgColor.withValues(alpha: 0.0),
                          ],
                    stops: const [0.0, 0.28, 0.58, 0.82, 1.0],
                  ),
                ),
              ),

              // 2. LARGE ORGANIC AMBIENT GLOW TOWARD THE RIGHT (Fresh Calora Lime Bloom)
              Positioned(
                top: -60,
                right: -50,
                width: 380,
                height: 420,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(0.1, -0.1),
                        radius: 0.75,
                        colors: isDark
                            ? [
                                AppColors.accent.withValues(alpha: 0.12),
                                const Color(0xFF2E5E38).withValues(alpha: 0.50),
                                const Color(0xFF1E3E24).withValues(alpha: 0.20),
                                Colors.transparent,
                              ]
                            : [
                                const Color(0xFF88D960).withValues(alpha: 0.65), // Fresh sunny lime bloom
                                AppColors.accent.withValues(alpha: 0.28),       // Signature Calora lime glow (#B8FF3B)
                                const Color(0xFF5ABF77).withValues(alpha: 0.35), // Fresh light spring green
                                Colors.transparent,
                              ],
                        stops: const [0.0, 0.35, 0.65, 1.0],
                      ),
                    ),
                  ),
                ),
              ),

              // 3. CRISP TOP-LEFT ACCENT (Subtle organic depth without heaviness)
              Positioned(
                top: -40,
                left: -40,
                width: 260,
                height: 260,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          (isDark
                              ? const Color(0xFF0F1E14)
                              : const Color(0xFF24603B)).withValues(alpha: 0.55),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 4. DOWNWARD SOFT MIST (Seamless bleed into white content background)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 140,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        bgColor.withValues(alpha: 0.0),
                        bgColor.withValues(alpha: 0.40),
                        bgColor.withValues(alpha: 0.85),
                        bgColor,
                      ],
                      stops: const [0.0, 0.40, 0.75, 1.0],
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
}



/// The circular aura with white sparkle button for Screen 2 (Trends)
/// Infused with Calora's signature lime green and deep emerald aesthetic.
class CompactAuraOrb extends StatelessWidget {
  const CompactAuraOrb({
    super.key,
    this.size = 110,
    this.isDark = false,
  });

  final double size;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ambient blurred lime glow (cached inside RepaintBoundary)
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                width: size * 0.90,
                height: size * 0.90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(0.1, -0.1),
                    radius: 0.85,
                    colors: isDark
                        ? [
                            AppColors.accent.withValues(alpha: 0.28),
                            const Color(0xFF064E3B).withValues(alpha: 0.60),
                            Colors.transparent,
                          ]
                        : [
                            AppColors.accent.withValues(alpha: 0.55),
                            const Color(0xFF86EFAC).withValues(alpha: 0.35),
                            Colors.transparent,
                          ],
                    stops: const [0.0, 0.50, 1.0],
                  ),
                ),
              ),
            ),

          // Inner dark vortex (matching deep center)
          Container(
            width: size * 0.52,
            height: size * 0.52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  (isDark ? const Color(0xFF052E16) : const Color(0xFF064E3B))
                      .withValues(alpha: isDark ? 0.92 : 0.70),
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),

          // Floating circular sparkle button with lime accent
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.45),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: Color(0xFF15803D),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

// Backwards compatibility alias
class OrganicAura extends StatelessWidget {
  const OrganicAura({
    super.key,
    this.size = 110,
    this.showSparkle = true,
  });

  final double size;
  final bool showSparkle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CompactAuraOrb(size: size, isDark: isDark);
  }
}
