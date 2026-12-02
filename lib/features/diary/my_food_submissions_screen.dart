import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/food_category.dart';
import '../../models/food_request.dart';
import 'food_request_screen.dart';
import 'providers/food_request_provider.dart';
import 'widgets/nutrition_breakdown_card.dart';

/// CALORA — MY FOOD SUBMISSIONS SCREEN
///
/// Strictly aligned with `design.md`:
/// - Dual-theme surfaces (`#0F1410`/`#181E19` dark, `#FAFAF8`/`#FFFFFF` light)
/// - Crisp `1px` hairline borders in dark mode, whisper-soft shadows in light
/// - Calm semantic dot status badges (no yellow slop)
/// - `#B8FF3B` primary actions always paired with `#111111` dark ink
class MyFoodSubmissionsScreen extends ConsumerStatefulWidget {
  const MyFoodSubmissionsScreen({super.key});

  @override
  ConsumerState<MyFoodSubmissionsScreen> createState() =>
      _MyFoodSubmissionsScreenState();
}

class _MyFoodSubmissionsScreenState
    extends ConsumerState<MyFoodSubmissionsScreen> {
  String _statusFilter =
      'all'; // 'all' | 'pending' | 'needs_revision' | 'approved' | 'rejected'

  void _openSubmitFood(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const FoodRequestScreen(),
      ),
    );
  }

  void _openDetailSheet(
    BuildContext context,
    FoodRequest request,
    bool isDark,
  ) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _FoodSubmissionDetailSheet(
        request: request,
        isDark: isDark,
        onEdit: () async {
          Navigator.of(sheetContext).pop();
          await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => FoodRequestScreen(editRequest: request),
            ),
          );
        },
        onDelete: () async {
          Navigator.of(sheetContext).pop();
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogCtx) => _DeleteConfirmDialog(
              isDark: isDark,
              foodName: request.foodName,
            ),
          );
          if (confirmed == true) {
            ref.read(foodRequestProvider.notifier).delete(request.id);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'profile.submissionDeleted'.tr(),
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                  backgroundColor: AppColors.danger,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.all(16),
                ),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(foodRequestProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isId = context.locale.languageCode == 'id';

    final bgColor = isDark ? AppColors.darkBg : AppColors.lightBg;
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final surfaceAlt =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final ordered = [...requests]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final pendingCount =
        ordered.where((r) => r.status.toLowerCase() == 'pending').length;
    final needsRevisionCount = ordered
        .where((r) => r.status.toLowerCase() == 'needs_revision')
        .length;
    final approvedCount =
        ordered.where((r) => r.status.toLowerCase() == 'approved').length;
    final rejectedCount =
        ordered.where((r) => r.status.toLowerCase() == 'rejected').length;

    final filtered = _statusFilter == 'all'
        ? ordered
        : ordered
            .where((r) => r.status.toLowerCase() == _statusFilter)
            .toList();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          splashRadius: 20,
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 16,
            color: textPrimary,
          ),
        ),
        title: Text(
          'profile.myFoodRequests'.tr(),
          style: GoogleFonts.inter(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: textPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ),
      floatingActionButton: ordered.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openSubmitFood(context),
              backgroundColor: AppColors.accent,
              foregroundColor: const Color(0xFF111111),
              elevation: isDark ? 0 : 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                'profile.submitFood'.tr(),
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111111),
                ),
              ),
            ),
      body: RefreshIndicator(
        color: isDark ? AppColors.accent : AppColors.lightTextPrimary,
        onRefresh: () => ref.read(foodRequestProvider.notifier).reload(),
        child: ordered.isEmpty
            ? SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.75,
                  child: _EmptySubmissionsState(
                    onSubmit: () => _openSubmitFood(context),
                    isDark: isDark,
                    surfaceAlt: surfaceAlt,
                    borderColor: borderColor,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                ),
              )
            : Column(
                children: [
                  // Filter Pills
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _StatusFilterChip(
                            label: isId
                                ? 'Semua (${ordered.length})'
                                : 'All (${ordered.length})',
                            isSelected: _statusFilter == 'all',
                            isDark: isDark,
                            surfaceAlt: surfaceAlt,
                            borderColor: borderColor,
                            textSecondary: textSecondary,
                            onTap: () => _setFilter('all'),
                          ),
                          const SizedBox(width: 8),
                          _StatusFilterChip(
                            label: isId
                                ? 'Menunggu ($pendingCount)'
                                : 'Pending ($pendingCount)',
                            isSelected: _statusFilter == 'pending',
                            isDark: isDark,
                            surfaceAlt: surfaceAlt,
                            borderColor: borderColor,
                            textSecondary: textSecondary,
                            onTap: () => _setFilter('pending'),
                          ),
                          const SizedBox(width: 8),
                          _StatusFilterChip(
                            label: isId
                                ? 'Butuh Revisi ($needsRevisionCount)'
                                : 'Needs Revision ($needsRevisionCount)',
                            isSelected: _statusFilter == 'needs_revision',
                            isDark: isDark,
                            surfaceAlt: surfaceAlt,
                            borderColor: borderColor,
                            textSecondary: textSecondary,
                            onTap: () => _setFilter('needs_revision'),
                          ),
                          const SizedBox(width: 8),
                          _StatusFilterChip(
                            label: isId
                                ? 'Disetujui ($approvedCount)'
                                : 'Approved ($approvedCount)',
                            isSelected: _statusFilter == 'approved',
                            isDark: isDark,
                            surfaceAlt: surfaceAlt,
                            borderColor: borderColor,
                            textSecondary: textSecondary,
                            onTap: () => _setFilter('approved'),
                          ),
                          const SizedBox(width: 8),
                          _StatusFilterChip(
                            label: isId
                                ? 'Ditolak ($rejectedCount)'
                                : 'Rejected ($rejectedCount)',
                            isSelected: _statusFilter == 'rejected',
                            isDark: isDark,
                            surfaceAlt: surfaceAlt,
                            borderColor: borderColor,
                            textSecondary: textSecondary,
                            onTap: () => _setFilter('rejected'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              isId
                                  ? 'Tidak ada pengajuan dengan status ini.'
                                  : 'No submissions in this status.',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                color: textSecondary,
                              ),
                            ),
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final req = filtered[index];
                              return _FoodSubmissionCard(
                                request: req,
                                isDark: isDark,
                                surfaceColor: surfaceColor,
                                surfaceAlt: surfaceAlt,
                                borderColor: borderColor,
                                textPrimary: textPrimary,
                                textSecondary: textSecondary,
                                onTap: () =>
                                    _openDetailSheet(context, req, isDark),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  void _setFilter(String filter) {
    HapticFeedback.selectionClick();
    setState(() => _statusFilter = filter);
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.surfaceAlt,
    required this.borderColor,
    required this.textSecondary,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isDark;
  final Color surfaceAlt;
  final Color borderColor;
  final Color textSecondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg =
        isDark ? AppColors.accent : AppColors.lightTextPrimary;
    final activeFg =
        isDark ? const Color(0xFF111111) : Colors.white;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: isSelected ? activeBg : borderColor,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? activeFg : textSecondary,
          ),
        ),
      ),
    );
  }
}

// ── SUBMISSION CARD ─────────────────────────────────────────────────────────

class _FoodSubmissionCard extends StatelessWidget {
  const _FoodSubmissionCard({
    required this.request,
    required this.isDark,
    required this.surfaceColor,
    required this.surfaceAlt,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    this.onTap,
  });

  final FoodRequest request;
  final bool isDark;
  final Color surfaceColor;
  final Color surfaceAlt;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback? onTap;

  IconData _categoryIcon(String name) {
    switch (name.toLowerCase()) {
      case 'protein':
      case 'meat':
        return Icons.fitness_center_rounded;
      case 'carbs':
      case 'rice':
        return Icons.grain_rounded;
      case 'plant':
      case 'veggies':
        return Icons.eco_rounded;
      case 'drinks':
        return Icons.local_drink_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  String _categoryName() {
    if (request.categoryName != null && request.categoryName!.isNotEmpty) {
      return request.categoryName!;
    }
    final match = defaultFoodCategories.firstWhere(
      (cat) => cat.id == request.categoryId,
      orElse: () => defaultFoodCategories.first,
    );
    return match.name;
  }

  ({Color dotColor, Color textColor, String label}) _statusMeta() =>
      _foodRequestStatusMeta(
        request.status,
        isDark: isDark,
        fallbackTextColor: textSecondary,
      );

  String _formatDate(DateTime date, BuildContext context) {
    final isId = context.locale.languageCode == 'id';
    final diff = DateTime.now().difference(date);

    if (diff.inHours < 24 && diff.inDays == 0) {
      if (diff.inHours == 0) {
        final m = diff.inMinutes.clamp(1, 60);
        return isId ? '$m mnt lalu' : '${m}m ago';
      }
      return isId ? '${diff.inHours} jam lalu' : '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return isId ? '${diff.inDays} hari lalu' : '${diff.inDays}d ago';
    }
    return DateFormat('d MMM', context.locale.languageCode).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final categoryName = _categoryName();
    final categoryIcon = _categoryIcon(categoryName);
    final status = _statusMeta();
    final dateStr = _formatDate(request.createdAt, context);
    final statusLower = request.status.toLowerCase();
    final isNeedsRevision = statusLower == 'needs_revision';
    final isRejected = statusLower == 'rejected';
    final hasModeratorFeedback = isNeedsRevision || isRejected;
    final feedbackAccentColor =
        isNeedsRevision ? AppColors.warning : AppColors.danger;
    final feedbackTextColor = isNeedsRevision
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
        : (isDark ? const Color(0xFFFF9494) : AppColors.danger);

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: AppShadows.card(isDark),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        categoryIcon,
                        size: 20,
                        color: isDark
                            ? AppColors.accent
                            : const Color(0xFF2E6319),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request.foodName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            request.barcode != null &&
                                    request.barcode!.isNotEmpty
                                ? '${request.servingLabel} · ${request.barcode}'
                                : '${request.servingLabel} · $categoryName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Calm Minimalist Status Pill (dot + label)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: status.dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            status.label,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: status.textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                Container(height: 0.8, color: borderColor),
                const SizedBox(height: 10),

                // Macro Chips & Calories
                Row(
                  children: [
                    CaloraMacroChip(
                      label: 'P',
                      grams: request.proteinG,
                      color: AppColors.protein,
                      isDark: isDark,
                    ),
                    const SizedBox(width: 6),
                    CaloraMacroChip(
                      label: 'C',
                      grams: request.carbsG,
                      color: AppColors.carbs,
                      isDark: isDark,
                    ),
                    const SizedBox(width: 6),
                    CaloraMacroChip(
                      label: 'F',
                      grams: request.fatG,
                      color: AppColors.fat,
                      isDark: isDark,
                    ),
                    const Spacer(),
                    Text(
                      '${request.calories}',
                      style: GoogleFonts.inter(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 2.5),
                    Text(
                      'kcal',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.accent
                            : const Color(0xFF2E6319),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '· $dateStr',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),

                // Moderator revision / rejection feedback preview
                if (hasModeratorFeedback &&
                    request.notes != null &&
                    request.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: feedbackAccentColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: feedbackAccentColor.withValues(alpha: 0.30),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      request.notes!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 1.35,
                        color: feedbackTextColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── SUBMISSION DETAIL SHEET ─────────────────────────────────────────────────

class _FoodSubmissionDetailSheet extends StatelessWidget {
  const _FoodSubmissionDetailSheet({
    required this.request,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
  });

  final FoodRequest request;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _categoryName() {
    if (request.categoryName != null && request.categoryName!.isNotEmpty) {
      return request.categoryName!;
    }
    final match = defaultFoodCategories.firstWhere(
      (cat) => cat.id == request.categoryId,
      orElse: () => defaultFoodCategories.first,
    );
    return match.name;
  }

  ({Color dotColor, Color textColor, String label}) _statusMeta() =>
      _foodRequestStatusMeta(
        request.status,
        isDark: isDark,
        fallbackTextColor:
            isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
      );

  @override
  Widget build(BuildContext context) {
    final categoryName = _categoryName();
    final status = _statusMeta();

    final statusLower = request.status.toLowerCase();
    final isApproved = statusLower == 'approved';
    final isNeedsRevision = statusLower == 'needs_revision';
    final isRejected = statusLower == 'rejected';
    final needsAction = isNeedsRevision || isRejected;
    final feedbackAccent =
        isNeedsRevision ? AppColors.warning : AppColors.danger;
    final feedbackLabelColor = isNeedsRevision
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
        : AppColors.danger;

    final bgColor = isDark ? AppColors.darkBg : AppColors.lightBg;
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final surfaceAlt =
        isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.80,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 6),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 14, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: status.dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        status.label,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: status.textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: surfaceAlt,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.8, color: borderColor),

          // Content
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.foodName,
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$categoryName · ${DateFormat('d MMM yyyy, HH:mm').format(request.createdAt)}',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                  if (request.barcode != null &&
                      request.barcode!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.qr_code_2_rounded,
                            size: 14,
                            color: textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            request.barcode!,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),

                  // Design.md Calorie Hero + 3-Col Macro Grid
                  CaloraNutritionHeroCard(
                    calories: request.calories,
                    proteinG: request.proteinG,
                    carbsG: request.carbsG,
                    fatG: request.fatG,
                    isDark: isDark,
                    servingSubtitle: request.servingLabel,
                  ),

                  if (request.notes != null &&
                      request.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      needsAction
                          ? 'profile.curatorNotesTitle'.tr().toUpperCase()
                          : 'profile.userNotesTitle'.tr().toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: needsAction ? feedbackLabelColor : textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: needsAction
                            ? feedbackAccent.withValues(alpha: 0.10)
                            : surfaceColor,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: needsAction
                              ? feedbackAccent.withValues(alpha: 0.30)
                              : borderColor,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        request.notes!,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          height: 1.45,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Docked Bottom Actions
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border(top: BorderSide(color: borderColor, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: isApproved
                  ? SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: surfaceAlt,
                          foregroundColor: textPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            side: BorderSide(color: borderColor, width: 1),
                          ),
                        ),
                        child: Text(
                          'profile.close'.tr(),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: onDelete,
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: AppColors.danger,
                              side: BorderSide(
                                color: AppColors.danger.withValues(alpha: 0.35),
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                              ),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: onEdit,
                              icon: const Icon(Icons.edit_rounded, size: 17),
                              label: Text(
                                needsAction
                                    ? 'profile.reviseAndResubmit'.tr()
                                    : 'profile.editSubmission'.tr(),
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF111111),
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: const Color(0xFF111111),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

({Color dotColor, Color textColor, String label}) _foodRequestStatusMeta(
  String status, {
  required bool isDark,
  required Color fallbackTextColor,
}) {
  switch (status.toLowerCase()) {
    case 'approved':
      return (
        dotColor: AppColors.success,
        textColor: isDark ? AppColors.success : const Color(0xFF15803D),
        label: 'profile.statusApproved'.tr(),
      );
    case 'needs_revision':
      return (
        dotColor: AppColors.warning,
        textColor: isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
        label: 'profile.statusNeedsRevision'.tr(),
      );
    case 'rejected':
      return (
        dotColor: AppColors.danger,
        textColor: AppColors.danger,
        label: 'profile.statusRejected'.tr(),
      );
    case 'pending':
    default:
      return (
        dotColor: AppColors.warning,
        textColor: fallbackTextColor,
        label: 'profile.statusPending'.tr(),
      );
  }
}

class _DeleteConfirmDialog extends StatelessWidget {
  const _DeleteConfirmDialog({
    required this.isDark,
    required this.foodName,
  });

  final bool isDark;
  final String foodName;

  @override
  Widget build(BuildContext context) {
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return AlertDialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      title: Text(
        'profile.cancelSubmissionConfirm'.tr(),
        style: GoogleFonts.inter(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      content: Text(
        'profile.cancelSubmissionSubtitle'.tr(),
        style: GoogleFonts.inter(
          fontSize: 13.5,
          color: textSecondary,
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            'profile.close'.tr(),
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              color: textSecondary,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
          child: Text(
            'profile.cancelSubmission'.tr(),
            style: GoogleFonts.inter(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _EmptySubmissionsState extends StatelessWidget {
  const _EmptySubmissionsState({
    required this.onSubmit,
    required this.isDark,
    required this.surfaceAlt,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
  });

  final VoidCallback onSubmit;
  final bool isDark;
  final Color surfaceAlt;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: surfaceAlt,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 1),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.restaurant_menu_rounded,
                size: 32,
                color: isDark ? AppColors.accent : const Color(0xFF2E6319),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'profile.requestsEmptyTitle'.tr(),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'profile.requestsEmptyBody'.tr(),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                height: 1.45,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: onSubmit,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  'diary.foodRequest.title'.tr(),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111111),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: const Color(0xFF111111),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
