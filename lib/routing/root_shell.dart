import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';

import '../features/dashboard/dashboard_screen.dart';
import '../features/diary/food_diary_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/profile/profile_screen.dart';
import 'widgets/draggable_pill_navigation.dart';

/// The main authenticated app shell.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const _tabs = [
    DashboardScreen(),
    FoodDiaryScreenNoAppBar(),
    InsightsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final destinations = [
      NavDestination(
        icon: Icons.dashboard_rounded,
        label: 'navigation.home'.tr(),
      ),
      NavDestination(
        icon: Icons.restaurant_menu_rounded,
        label: 'navigation.diary'.tr(),
      ),
      NavDestination(
        icon: Icons.insights_rounded,
        label: 'navigation.insights'.tr(),
      ),
      NavDestination(
        icon: Icons.person_rounded,
        label: 'navigation.profile'.tr(),
      ),
    ];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AnimatedIndexedStack(
        index: _index,
        children: _tabs,
      ),
      bottomNavigationBar: DraggablePillNavigation(
        currentIndex: _index,
        destinations: destinations,
        onSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}

class AnimatedIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final Duration duration;

  const AnimatedIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 240),
  });

  @override
  State<AnimatedIndexedStack> createState() => _AnimatedIndexedStackState();
}

class _AnimatedIndexedStackState extends State<AnimatedIndexedStack> {
  late final List<bool> _activated;
  final List<Timer> _warmupTimers = [];
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.index;
    _activated = List<bool>.generate(
      widget.children.length,
      (i) => i == widget.index,
    );

    // Pre-warm inactive tabs sequentially after the initial tab paints so
    // first-time tab taps don't inflate complex trees on the animation frame.
    int step = 0;
    for (int i = 0; i < widget.children.length; i++) {
      if (i == widget.index) continue;
      step++;
      final tabIndex = i;
      _warmupTimers.add(
        Timer(Duration(milliseconds: 140 * step), () {
          if (!mounted || _activated[tabIndex]) return;
          setState(() {
            _activated[tabIndex] = true;
          });
        }),
      );
    }
  }

  @override
  void didUpdateWidget(AnimatedIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _currentIndex = widget.index;
      if (widget.index >= 0 && widget.index < _activated.length) {
        _activated[widget.index] = true;
      }
    }
  }

  @override
  void dispose() {
    for (final timer in _warmupTimers) {
      timer.cancel();
    }
    _warmupTimers.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Swap IndexedStack directly without a full-screen FadeTransition saveLayer
    // so DraggablePillNavigation animates at full 60/120fps without GPU stalls.
    return IndexedStack(
      index: _currentIndex,
      children: [
        for (int i = 0; i < widget.children.length; i++)
          _activated[i]
              ? TickerMode(
                  enabled: i == _currentIndex,
                  child: RepaintBoundary(child: widget.children[i]),
                )
              : const SizedBox.shrink(),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BACKUP NAVBAR (Original static pill navigation — kept intact for easy revert)
// To revert: simply replace DraggablePillNavigation above with _PillBottomNavigation
// ─────────────────────────────────────────────────────────────────────────────

typedef _NavDestination = NavDestination;

// ignore: unused_element
class _PillBottomNavigation extends StatelessWidget {
  const _PillBottomNavigation({
    required this.currentIndex,
    required this.destinations,
    required this.onSelected,
  });

  final int currentIndex;
  final List<NavDestination> destinations;
  final ValueChanged<int> onSelected;

  static const _duration = Duration(milliseconds: 360);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(22, 0, 22, bottomInset + 12),
      child: SizedBox(
        height: 58,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const itemGap = 6.0;
            const horizontalPadding = 7.0;
            const inactiveWidth = 44.0;
            const maxActiveWidth = 104.0;
            final available = constraints.maxWidth - (horizontalPadding * 2);
            final activeWidth =
                (available -
                        (inactiveWidth * (destinations.length - 1)) -
                        (itemGap * (destinations.length - 1)))
                    .clamp(104.0, maxActiveWidth);

            return Align(
              alignment: Alignment.bottomCenter,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : const Color(0xFF1F1F1F),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: isDark
                      ? Border.all(color: AppColors.darkBorder, width: 1)
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.18),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(horizontalPadding),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < destinations.length; i++) ...[
                        _PillNavigationItem(
                          destination: destinations[i],
                          isSelected: i == currentIndex,
                          activeWidth: activeWidth,
                          inactiveWidth: inactiveWidth,
                          activeFill: AppColors.accent,
                          selectedColor: const Color(0xFF0F1410),
                          inactiveColor: isDark ? AppColors.darkTextSecondary : Colors.white,
                          textStyle: theme.textTheme.labelSmall,
                          duration: _duration,
                          onTap: () => onSelected(i),
                        ),
                        if (i != destinations.length - 1)
                          const SizedBox(width: itemGap),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PillNavigationItem extends StatelessWidget {
  const _PillNavigationItem({
    required this.destination,
    required this.isSelected,
    required this.activeWidth,
    required this.inactiveWidth,
    required this.activeFill,
    required this.selectedColor,
    required this.inactiveColor,
    required this.textStyle,
    required this.duration,
    required this.onTap,
  });

  final _NavDestination destination;
  final bool isSelected;
  final double activeWidth;
  final double inactiveWidth;
  final Color activeFill;
  final Color selectedColor;
  final Color inactiveColor;
  final TextStyle? textStyle;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? selectedColor : inactiveColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          width: isSelected ? activeWidth : inactiveWidth,
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: isSelected ? activeFill : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.02 : 1,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: Icon(destination.icon, size: 20, color: color),
              ),
              ClipRect(
                child: AnimatedAlign(
                  widthFactor: isSelected ? 1 : 0,
                  alignment: Alignment.centerLeft,
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: isSelected ? 1 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    child: AnimatedSlide(
                      offset: Offset(isSelected ? 0 : -0.25, 0),
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: textStyle?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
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

/// Wraps FoodDiaryScreen without pushing a new route — used as a tab.
class FoodDiaryScreenNoAppBar extends StatelessWidget {
  const FoodDiaryScreenNoAppBar({super.key});

  @override
  Widget build(BuildContext context) =>
      const FoodDiaryScreen(showBackButton: false);
}
