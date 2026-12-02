import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

/// Frosted circular HUD control shared by AI Food & Barcode camera screens.
class ScannerFrostedIconButton extends StatelessWidget {
  const ScannerFrostedIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.iconColor = Colors.white,
    this.isLightSurface = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color iconColor;
  final bool isLightSurface;

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: isLightSurface ? 0 : 14,
            sigmaY: isLightSurface ? 0 : 14,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isLightSurface
                  ? Colors.white
                  : Colors.black.withValues(alpha: 0.42),
              shape: BoxShape.circle,
              border: Border.all(
                color: isLightSurface
                    ? Colors.black.withValues(alpha: 0.06)
                    : Colors.white.withValues(alpha: 0.16),
                width: 0.8,
              ),
              boxShadow: isLightSurface
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 19,
              color: isLightSurface ? const Color(0xFF0F1410) : iconColor,
            ),
          ),
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Quiet frosted helper caption for camera viewfinders (no drop-shadow slop).
class ScannerViewfinderHintPill extends StatelessWidget {
  const ScannerViewfinderHintPill({
    super.key,
    required this.text,
    this.isHighlighted = false,
  });

  final String text;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.46),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isHighlighted
                  ? AppColors.accent.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.14),
              width: 0.7,
            ),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: isHighlighted
                  ? AppColors.accent
                  : Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimalist Apple-inspired frosted status HUD with staggered pulse dots
/// and calm stepped progress labels for photo analysis & barcode lookup.
class ScannerStatusHud extends StatefulWidget {
  const ScannerStatusHud({
    super.key,
    required this.stages,
    this.cancelLabel,
    this.onCancel,
    this.stageInterval = const Duration(milliseconds: 1350),
  });

  final List<String> stages;
  final String? cancelLabel;
  final VoidCallback? onCancel;
  final Duration stageInterval;

  @override
  State<ScannerStatusHud> createState() => _ScannerStatusHudState();
}

class _ScannerStatusHudState extends State<ScannerStatusHud>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dotsController;
  Timer? _stageTimer;
  int _stageIndex = 0;

  @override
  void initState() {
    super.initState();
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..repeat();

    if (widget.stages.length > 1) {
      _stageTimer = Timer.periodic(widget.stageInterval, (_) {
        if (!mounted) return;
        if (_stageIndex < widget.stages.length - 1) {
          setState(() => _stageIndex++);
        } else {
          _stageTimer?.cancel();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant ScannerStatusHud oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stages.length != widget.stages.length ||
        (widget.stages.isNotEmpty &&
            oldWidget.stages.isNotEmpty &&
            oldWidget.stages.first != widget.stages.first)) {
      _stageIndex = 0;
    }
  }

  @override
  void dispose() {
    _stageTimer?.cancel();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentText = widget.stages.isEmpty
        ? ''
        : widget.stages[_stageIndex.clamp(0, widget.stages.length - 1)];

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            16,
            11,
            widget.onCancel != null ? 10 : 18,
            11,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF0E120F).withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 0.7,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _CaloraPulseDots(animation: _dotsController),
              const SizedBox(width: 11),
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) {
                    final offset = Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(anim);
                    return FadeTransition(
                      opacity: anim,
                      child: SlideTransition(position: offset, child: child),
                    );
                  },
                  child: Text(
                    currentText,
                    key: ValueKey<String>(currentText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              if (widget.onCancel != null && widget.cancelLabel != null) ...[
                const SizedBox(width: 12),
                Container(
                  width: 0.8,
                  height: 16,
                  color: Colors.white.withValues(alpha: 0.16),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onCancel!();
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      widget.cancelLabel!,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CaloraPulseDots extends StatelessWidget {
  const _CaloraPulseDots({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = (t - index * 0.18) % 1.0;
            final wave = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);
            final scale = 0.76 + (0.36 * wave);
            final opacity = 0.42 + (0.58 * wave);

            return Padding(
              padding: EdgeInsets.only(right: index == 2 ? 0 : 4),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 5.5,
                  height: 5.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withValues(alpha: opacity),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
