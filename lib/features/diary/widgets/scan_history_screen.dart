import 'dart:io';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/meal_time_resolver.dart';
import '../../../models/scan_history_item.dart';
import '../food_diary_screen.dart';
import '../providers/diary_provider.dart';
import '../providers/scan_history_provider.dart';
import 'ai_scanner_sheet.dart';

/// CALORA — SCAN HISTORY SCREEN
///
/// Built strictly from Calora's core main-page UI patterns:
/// - Soft botanical top canopy (Dashboard / Food Diary / Insights)
/// - Pill search bar & clean segmented toggle (Food Diary / AddFoodSheet)
/// - Date-grouped unified white/darkSurface cards with 0.5px inset dividers
///   (Notifications / Profile)
/// - Editorial 3-level food rows with swipe-to-delete (AddFoodSheet / FoodCard)
/// - Tapping any item reuses the existing Food Search detail modal (`AddFoodSheet`)
class ScanHistoryScreen extends ConsumerStatefulWidget {
  const ScanHistoryScreen({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ScanHistoryScreen(),
      ),
    );
  }

  @override
  ConsumerState<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends ConsumerState<ScanHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedFilterIndex = 0; // 0: All, 1: Photo AI, 2: Barcode
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(scanHistoryProvider.notifier).load();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isId = context.locale.languageCode == 'id';
    final history = ref.watch(scanHistoryProvider);

    final query = _searchQuery.trim().toLowerCase();
    final filteredList = history.where((item) {
      if (_selectedFilterIndex == 1 && item.scanType != ScanType.ai) {
        return false;
      }
      if (_selectedFilterIndex == 2 && item.scanType != ScanType.barcode) {
        return false;
      }
      if (query.isNotEmpty) {
        final nameMatch = item.foodName.toLowerCase().contains(query);
        final barcodeMatch =
            item.barcode != null && item.barcode!.toLowerCase().contains(query);
        return nameMatch || barcodeMatch;
      }
      return true;
    }).toList();

    final groupedDays = _groupByDate(filteredList);

    final bgColor = isDark ? AppColors.darkBg : AppColors.lightBg;
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final surfaceAlt =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final dividerColor =
        isDark ? const Color(0xFF283028) : const Color(0xFFEFEFEF);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textTertiary =
        isDark ? AppColors.darkTextTertiary : const Color(0xFF9CA3AF);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Soft botanical gradient canopy matching Dashboard & Food Diary
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 240,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      isDark
                          ? const Color(0xFF1C2B1E)
                          : const Color.fromARGB(255, 214, 253, 150),
                      bgColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top Header Bar (circular back + centered title + circular clear)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: Row(
                    children: [
                      _CircleHeaderButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        isDark: isDark,
                        onTap: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          isId ? 'Riwayat Scan' : 'Scan History',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      if (history.isNotEmpty)
                        _CircleHeaderButton(
                          icon: Icons.delete_outline_rounded,
                          iconColor: AppColors.danger,
                          isDark: isDark,
                          onTap: () => _confirmClearAll(context, isDark, isId),
                        )
                      else
                        const SizedBox(width: 40),
                    ],
                  ),
                ),

                // Search & Segmented Filter (only shown when there is history)
                if (history.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(999),
                        border: isDark
                            ? Border.all(
                                color: AppColors.darkBorder
                                    .withValues(alpha: 0.72),
                                width: 0.8,
                              )
                            : null,
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          hintText: isId
                              ? 'Cari makanan atau barcode...'
                              : 'Search scanned foods or barcode...',
                          hintStyle: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: textTertiary,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: textSecondary,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: textSecondary,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),

                  // Segmented Track (matches AddFoodSheet portion toggle)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(999),
                        border: isDark
                            ? Border.all(
                                color: AppColors.darkBorder
                                    .withValues(alpha: 0.72),
                                width: 0.8,
                              )
                            : null,
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                      child: Row(
                        children: [
                          _SegmentedOption(
                            label: isId ? 'Semua' : 'All',
                            isSelected: _selectedFilterIndex == 0,
                            textSecondary: textSecondary,
                            onTap: () => _selectFilter(0),
                          ),
                          _SegmentedOption(
                            label: isId ? 'Foto AI' : 'AI Photo',
                            isSelected: _selectedFilterIndex == 1,
                            textSecondary: textSecondary,
                            onTap: () => _selectFilter(1),
                          ),
                          _SegmentedOption(
                            label: 'Barcode',
                            isSelected: _selectedFilterIndex == 2,
                            textSecondary: textSecondary,
                            onTap: () => _selectFilter(2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // Content Body
                Expanded(
                  child: history.isEmpty
                      ? _EmptyHistoryView(
                          isDark: isDark,
                          isId: isId,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          onStartScan: () =>
                              FoodDiaryScreen.openScanOptionsSheet(context),
                        )
                      : filteredList.isEmpty
                          ? _NoMatchView(
                              isId: isId,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                              isDark: isDark,
                              onReset: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedFilterIndex = 0;
                                });
                              },
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                4,
                                20,
                                40,
                              ),
                              itemCount: groupedDays.length,
                              itemBuilder: (context, groupIndex) {
                                final group = groupedDays[groupIndex];
                                final headerLabel =
                                    _formatGroupHeader(group.day, isId);

                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: groupIndex == groupedDays.length - 1
                                        ? 0
                                        : 20,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          left: 4,
                                          bottom: 8,
                                        ),
                                        child: Text(
                                          headerLabel,
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: textSecondary,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: cardColor,
                                          borderRadius:
                                              BorderRadius.circular(22),
                                          border: isDark
                                              ? Border.all(
                                                  color: AppColors.darkBorder
                                                      .withValues(alpha: 0.72),
                                                  width: 0.8,
                                                )
                                              : null,
                                          boxShadow: isDark
                                              ? null
                                              : [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                            alpha: 0.035),
                                                    blurRadius: 18,
                                                    offset: const Offset(0, 6),
                                                  ),
                                                ],
                                        ),
                                        child: Column(
                                          children: [
                                            for (var i = 0;
                                                i < group.items.length;
                                                i++) ...[
                                              if (i > 0)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    left: 72,
                                                  ),
                                                  child: Divider(
                                                    height: 1,
                                                    thickness: 0.5,
                                                    color: dividerColor,
                                                  ),
                                                ),
                                              _ScanHistoryRow(
                                                item: group.items[i],
                                                isDark: isDark,
                                                isId: isId,
                                                surfaceAlt: surfaceAlt,
                                                textPrimary: textPrimary,
                                                textSecondary: textSecondary,
                                                textTertiary: textTertiary,
                                                onTap: () => _openFoodDetail(
                                                  group.items[i],
                                                ),
                                                onQuickLog: () =>
                                                    _logItemToDiary(
                                                  group.items[i],
                                                ),
                                                onDismissed: () => ref
                                                    .read(scanHistoryProvider
                                                        .notifier)
                                                    .deleteScan(
                                                      group.items[i].id,
                                                    ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _selectFilter(int index) {
    if (_selectedFilterIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedFilterIndex = index);
  }

  /// Reuses Calora's existing AI Scan detail screen when a captured photo
  /// exists on disk, or the Food Search detail modal (`AddFoodSheet`) when there is no photo.
  void _openFoodDetail(ScanHistoryItem item) {
    HapticFeedback.selectionClick();
    final meal = MealTimeResolver.resolveCurrentMeal(
      requestedMeal: item.suggestedMeal,
    );
    final path = item.imagePath?.trim();
    final hasLocalImage = !kIsWeb &&
        path != null &&
        path.isNotEmpty &&
        File(path).existsSync();

    if (hasLocalImage) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => AiScannerSheet(
            initialMeal: meal,
            date: DateTime.now(),
            historyFood: item.toFood(),
            historyImagePath: path,
          ),
        ),
      );
      return;
    }

    FoodDiaryScreen.openAddFoodSheet(
      context,
      ref,
      meal: meal,
      date: DateTime.now(),
      initialFood: item.toFood(),
      popOnBack: true,
    );
  }

  void _logItemToDiary(ScanHistoryItem item) {
    HapticFeedback.mediumImpact();
    final food = item.toFood();
    final meal = MealTimeResolver.resolveCurrentMeal(
      requestedMeal: item.suggestedMeal,
    );
    final now = DateTime.now();

    ref.read(diaryProvider.notifier).add(
          food,
          1.0,
          meal,
          now,
          portionGrams: item.portionGrams,
        );

    FoodDiaryScreen.showFoodLoggedFeedback(
      context,
      ref,
      foodName: food.name,
      meal: meal,
      entryCalories: food.calories,
      date: now,
    );
  }

  List<_DateGroup> _groupByDate(List<ScanHistoryItem> items) {
    final grouped = <DateTime, List<ScanHistoryItem>>{};
    for (final item in items) {
      final day = DateUtils.dateOnly(item.scannedAt);
      grouped.putIfAbsent(day, () => []).add(item);
    }
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final day in days) _DateGroup(day: day, items: grouped[day]!),
    ];
  }

  String _formatGroupHeader(DateTime day, bool isId) {
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == today) return isId ? 'HARI INI' : 'TODAY';
    if (day == yesterday) return isId ? 'KEMARIN' : 'YESTERDAY';
    return DateFormat('d MMM yyyy', isId ? 'id' : 'en')
        .format(day)
        .toUpperCase();
  }

  void _confirmClearAll(BuildContext context, bool isDark, bool isId) {
    final surfaceColor = isDark ? AppColors.darkSurface : Colors.white;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          isId ? 'Hapus Semua Riwayat?' : 'Clear Scan History?',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: textPrimary,
          ),
        ),
        content: Text(
          isId
              ? 'Semua riwayat scan di perangkat ini akan dihapus.'
              : 'All saved scan results on this device will be removed.',
          style: GoogleFonts.inter(
            fontSize: 13.5,
            color: textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              isId ? 'Batal' : 'Cancel',
              style: GoogleFonts.inter(
                color: textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              ref.read(scanHistoryProvider.notifier).clearHistory();
              Navigator.pop(ctx);
            },
            child: Text(
              isId ? 'Hapus' : 'Clear',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateGroup {
  const _DateGroup({required this.day, required this.items});
  final DateTime day;
  final List<ScanHistoryItem> items;
}

// ── HEADER CIRCLE BUTTON (matches DashboardScreen) ──────────────────────────

class _CircleHeaderButton extends StatelessWidget {
  const _CircleHeaderButton({
    required this.icon,
    required this.isDark,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: (isDark ? AppColors.darkBorder : AppColors.lightBorder)
              .withValues(alpha: 0.72),
          width: 0.8,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: Icon(
              icon,
              size: 18,
              color: iconColor ??
                  (isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

// ── SEGMENTED CONTROL TAB (matches AddFoodSheet toggle) ─────────────────────

class _SegmentedOption extends StatelessWidget {
  const _SegmentedOption({
    required this.label,
    required this.isSelected,
    required this.textSecondary,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color textSecondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? const Color(0xFF0F1410) : textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

// ── EDITORIAL SCAN ROW (matches FoodDiaryScreen search rows & FoodCard) ─────

class _ScanHistoryRow extends StatelessWidget {
  const _ScanHistoryRow({
    required this.item,
    required this.isDark,
    required this.isId,
    required this.surfaceAlt,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.onTap,
    required this.onQuickLog,
    required this.onDismissed,
  });

  final ScanHistoryItem item;
  final bool isDark;
  final bool isId;
  final Color surfaceAlt;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final VoidCallback onTap;
  final VoidCallback onQuickLog;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final isAi = item.scanType == ScanType.ai;
    final timeStr = DateFormat('HH:mm').format(item.scannedAt);
    final servingText = item.servingLabel ??
        (item.portionGrams != null
            ? '${item.portionGrams!.round()} g'
            : (isId ? '1 porsi' : '1 serving'));

    final p = item.proteinG.round();
    final c = item.carbsG.round();
    final f = item.fatG.round();

    final sourceLabel = isAi ? (isId ? 'Foto AI' : 'AI Scan') : 'Barcode';
    final macroLine = '$servingText · P ${p}g · C ${c}g · F ${f}g';
    final metaLine = (item.barcode != null && item.barcode!.isNotEmpty)
        ? '$timeStr · $sourceLabel · ${item.barcode}'
        : '$timeStr · $sourceLabel';

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.danger,
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
          size: 22,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Clean Thumbnail / Icon Tile
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 44,
                  height: 44,
                  color: isDark ? surfaceAlt : const Color(0xFFF3F6EE),
                  child: _buildThumbnail(isAi),
                ),
              ),
              const SizedBox(width: 12),

              // Editorial 3-line Food Info (no pill slop)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.foodName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      macroLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Calories Stack (matches FoodDiaryScreen search row & FoodCard)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${item.calories}',
                    style: GoogleFonts.inter(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'kcal',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),

              // Subtle Quick-Log Action
              Material(
                color: isDark ? surfaceAlt : const Color(0xFFF2F6EC),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onQuickLog,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: isDark
                          ? AppColors.accent
                          : const Color(0xFF2E6319),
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

  Widget _buildThumbnail(bool isAi) {
    final path = item.imagePath;
    if (path != null && path.isNotEmpty && !kIsWeb) {
      return Image.file(
        File(path),
        cacheWidth: 160,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _defaultIcon(isAi),
      );
    }
    return _defaultIcon(isAi);
  }

  Widget _defaultIcon(bool isAi) {
    return Center(
      child: Icon(
        isAi ? Icons.camera_alt_outlined : Icons.qr_code_2_rounded,
        size: 20,
        color: isDark ? AppColors.accent : const Color(0xFF2E6319),
      ),
    );
  }
}

// ── EMPTY STATES (using Calora's existing illustration assets) ──────────────

class _EmptyHistoryView extends StatelessWidget {
  const _EmptyHistoryView({
    required this.isDark,
    required this.isId,
    required this.textPrimary,
    required this.textSecondary,
    required this.onStartScan,
  });

  final bool isDark;
  final bool isId;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onStartScan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/scan.webp',
              height: 112,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16),
            Text(
              isId ? 'Belum Ada Riwayat Scan' : 'No Scan History Yet',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isId
                  ? 'Makanan dari Foto AI atau Barcode akan tersimpan di sini untuk dicatat ulang dengan cepat.'
                  : 'Foods scanned with AI camera or barcode appear here for quick re-logging.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                color: textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onStartScan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: const Color(0xFF0F1410),
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: Text(
                isId ? 'Mulai Scan' : 'Scan Food',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F1410),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoMatchView extends StatelessWidget {
  const _NoMatchView({
    required this.isId,
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.onReset,
  });

  final bool isId;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/notfound.webp',
              height: 92,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 14),
            Text(
              isId ? 'Tidak Ditemukan' : 'No Matching Scans',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isId
                  ? 'Coba kata kunci lain atau tampilkan semua filter.'
                  : 'Try another keyword or clear the active filter.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onReset,
              child: Text(
                isId ? 'Tampilkan Semua' : 'Show All',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.accent : const Color(0xFF2E6319),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
