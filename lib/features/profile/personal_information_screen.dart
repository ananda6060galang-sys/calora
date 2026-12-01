import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/age_calculator.dart';
import '../../core/utils/input_validators.dart';
import '../../core/widgets/calora_avatar.dart';
import '../../core/widgets/keyboard_inset_spacer.dart';
import '../../models/user_profile.dart';
import '../auth/providers/auth_provider.dart';
import '../dashboard/providers/profile_provider.dart';
import 'providers/weight_log_provider.dart';
import 'widgets/profile_photo_sheet.dart';

/// CALORA - PERSONAL INFORMATION SCREEN
///
/// Minimalist Apple-inspired overview and edit form matching NotificationsScreen:
/// - Warm off-white / dark canvas, crisp typography, no shadows
/// - Single unified inset cards with 0.5px hairline dividers
/// - Direct inline editing for name, gender, birth date, body metrics, and activity
class PersonalInformationScreen extends ConsumerStatefulWidget {
  const PersonalInformationScreen({super.key});

  /// Opens the edit form directly, without routing through this overview
  /// screen. Used by the profile "Edit Profile" shortcut.
  static void openEditSheet(BuildContext context, UserProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditPersonalDetailsSheet(profile: profile),
    );
  }

  @override
  ConsumerState<PersonalInformationScreen> createState() =>
      _PersonalInformationScreenState();
}

class _PersonalInformationScreenState
    extends ConsumerState<PersonalInformationScreen> {
  bool _isUploadingPhoto = false;

  String _activityLevelLabel(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return 'profile.activity.sedentary'.tr();
      case ActivityLevel.light:
        return 'profile.activity.light'.tr();
      case ActivityLevel.moderate:
        return 'profile.activity.moderate'.tr();
      case ActivityLevel.active:
        return 'profile.activity.active'.tr();
      case ActivityLevel.veryActive:
        return 'profile.activity.veryActive'.tr();
    }
  }

  void _openEditSheet(BuildContext context, UserProfile profile) {
    HapticFeedback.selectionClick();
    PersonalInformationScreen.openEditSheet(context, profile);
  }

  void _openPhotoPicker() {
    if (_isUploadingPhoto) return;
    ProfilePhotoSheet.show(
      context,
      ref,
      onUploadingChanged: (loading) {
        if (mounted) setState(() => _isUploadingPhoto = loading);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final currentUser = ref.watch(currentUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isId = context.locale.languageCode == 'id';

    final bgColor = isDark ? AppColors.darkBg : const Color(0xFFF9F9F8);
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final dividerColor =
        isDark ? const Color(0xFF283028) : const Color(0xFFEFEFEF);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF1A1A1A);
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF8A8A8A);
    final brandAccent = isDark ? AppColors.accent : const Color(0xFF2E6319);

    final derivedAge = calculateAge(profile.dateOfBirth);
    final displayName = profile.name.isNotEmpty
        ? profile.name
        : 'onboarding.defaultUser'.tr();
    final emailLabel =
        currentUser?.email != null && currentUser!.email!.isNotEmpty
            ? currentUser.email!
            : 'profile.caloraMember'.tr();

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
          'onboarding.personalInfoTitle'.tr(),
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => _openEditSheet(context, profile),
            child: Text(
              isId ? 'Ubah' : 'Edit',
              style: GoogleFonts.inter(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: brandAccent,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
        children: [
          // ── HEADER IDENTITY ──
          Center(
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    GestureDetector(
                      onTap: _openPhotoPicker,
                      child: CaloraAvatar(
                        avatarUrl: profile.avatarUrl,
                        displayName: displayName,
                        size: 76,
                        isDark: isDark,
                        isUploading: _isUploadingPhoto,
                      ),
                    ),
                    if (!_isUploadingPhoto)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _openPhotoPicker,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceAlt
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: dividerColor,
                                width: 1,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.edit_rounded,
                              size: 12,
                              color: brandAccent,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  emailLabel,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 26),

          // ── SECTION 1: IDENTITAS ──
          _InsetSectionLabel(
            text: 'profile.editGroupIdentity'.tr().toUpperCase(),
            textSecondary: textSecondary,
          ),
          _InsetCard(
            cardColor: cardColor,
            dividerColor: dividerColor,
            children: [
              _MinimalInfoRow(
                label: isId ? 'Nama' : 'Name',
                value: displayName,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () => _openEditSheet(context, profile),
              ),
              _HairlineDivider(dividerColor: dividerColor),
              _MinimalInfoRow(
                label: 'profile.gender'.tr(),
                value: profile.gender == Gender.male
                    ? 'profile.genderMale'.tr()
                    : 'profile.genderFemale'.tr(),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () => _openEditSheet(context, profile),
              ),
              _HairlineDivider(dividerColor: dividerColor),
              _MinimalInfoRow(
                label: 'onboarding.dobTitle'.tr(),
                value:
                    '${DateFormat('d MMM yyyy').format(profile.dateOfBirth)} · ${'profile.yearsOld'.tr(args: [derivedAge.toString()])}',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () => _openEditSheet(context, profile),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── SECTION 2: METRIK & AKTIVITAS ──
          _InsetSectionLabel(
            text: 'profile.editGroupBody'.tr().toUpperCase(),
            textSecondary: textSecondary,
          ),
          _InsetCard(
            cardColor: cardColor,
            dividerColor: dividerColor,
            children: [
              _MinimalInfoRow(
                label: 'profile.height'.tr(),
                value: '${profile.heightCm.round()} cm',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () => _openEditSheet(context, profile),
              ),
              _HairlineDivider(dividerColor: dividerColor),
              _MinimalInfoRow(
                label: 'profile.weight'.tr(),
                value: '${profile.weightKg.toStringAsFixed(1)} kg',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () => _openEditSheet(context, profile),
              ),
              _HairlineDivider(dividerColor: dividerColor),
              _MinimalInfoRow(
                label: 'profile.activityLevelTitle'.tr(),
                value: _activityLevelLabel(profile.activityLevel),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onTap: () => _openEditSheet(context, profile),
              ),
            ],
          ),

          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'profile.metabolicRecalibrationNote'.tr(),
              style: GoogleFonts.inter(
                fontSize: 11.5,
                height: 1.4,
                color: textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── EDIT PERSONAL DETAILS BOTTOM SHEET ──────────────────────────────────────

class _EditPersonalDetailsSheet extends ConsumerStatefulWidget {
  final UserProfile profile;

  const _EditPersonalDetailsSheet({required this.profile});

  @override
  ConsumerState<_EditPersonalDetailsSheet> createState() =>
      _EditPersonalDetailsSheetState();
}

class _EditPersonalDetailsSheetState
    extends ConsumerState<_EditPersonalDetailsSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;

  late final FocusNode _nameFocus;
  late final FocusNode _heightFocus;
  late final FocusNode _weightFocus;

  late Gender _selectedGender;
  late DateTime _selectedDob;
  late ActivityLevel _selectedActivityLevel;

  bool _isSaving = false;
  String? _nameError;
  String? _heightError;
  String? _weightError;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.name);
    _heightCtrl = TextEditingController(
      text: widget.profile.heightCm > 0
          ? widget.profile.heightCm.round().toString()
          : '',
    );
    _weightCtrl = TextEditingController(
      text: widget.profile.weightKg > 0
          ? widget.profile.weightKg.toStringAsFixed(1)
          : '',
    );

    _nameFocus = FocusNode();
    _heightFocus = FocusNode();
    _weightFocus = FocusNode();

    _selectedGender = widget.profile.gender;
    _selectedDob = widget.profile.dateOfBirth;
    _selectedActivityLevel = widget.profile.activityLevel;

    _nameFocus.addListener(() => setState(() {}));
    _heightFocus.addListener(() => setState(() {}));
    _weightFocus.addListener(() => setState(() {}));

    _nameCtrl.addListener(() {
      if (_nameError != null && _nameCtrl.text.trim().isNotEmpty) {
        setState(() => _nameError = null);
      }
    });
    _heightCtrl.addListener(() {
      if (_heightError != null) {
        setState(
          () => _heightError = InputValidators.validateHeight(_heightCtrl.text),
        );
      }
    });
    _weightCtrl.addListener(() {
      if (_weightError != null) {
        setState(
          () => _weightError = InputValidators.validateWeight(_weightCtrl.text),
        );
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _nameFocus.dispose();
    _heightFocus.dispose();
    _weightFocus.dispose();
    super.dispose();
  }

  int get _derivedAge => calculateAge(_selectedDob);

  double get _parsedHeight {
    final cleaned = _heightCtrl.text.replaceAll(',', '.');
    return double.tryParse(cleaned) ?? 0.0;
  }

  double get _parsedWeight {
    final cleaned = _weightCtrl.text.replaceAll(',', '.');
    return double.tryParse(cleaned) ?? 0.0;
  }

  void _validateAll() {
    setState(() {
      _nameError = _nameCtrl.text.trim().isEmpty
          ? 'profile.nameRequired'.tr()
          : null;
      _heightError = InputValidators.validateHeight(_heightCtrl.text);
      _weightError = InputValidators.validateWeight(_weightCtrl.text);
    });
  }

  bool get _isValid {
    _validateAll();
    return _nameError == null &&
        _heightError == null &&
        _weightError == null &&
        _parsedHeight >= InputValidators.minHeightCm &&
        _parsedWeight >= InputValidators.minWeightKg;
  }

  Future<void> _pickDateOfBirth() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 100, 1, 1);
    final lastDate = DateTime(now.year - 10, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDob.isBefore(lastDate) ? _selectedDob : lastDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: AppColors.accent,
                    onPrimary: Color(0xFF0F1410),
                    surface: AppColors.darkSurface,
                    onSurface: AppColors.darkTextPrimary,
                  )
                : const ColorScheme.light(
                    primary: Color(0xFF2E6319),
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: Color(0xFF1A1A1A),
                  ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedDob = picked);
    }
  }

  String _activityLevelLabel(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return 'profile.activity.sedentary'.tr();
      case ActivityLevel.light:
        return 'profile.activity.light'.tr();
      case ActivityLevel.moderate:
        return 'profile.activity.moderate'.tr();
      case ActivityLevel.active:
        return 'profile.activity.active'.tr();
      case ActivityLevel.veryActive:
        return 'profile.activity.veryActive'.tr();
    }
  }

  String _activityMultiplier(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return '1.2×';
      case ActivityLevel.light:
        return '1.375×';
      case ActivityLevel.moderate:
        return '1.55×';
      case ActivityLevel.active:
        return '1.725×';
      case ActivityLevel.veryActive:
        return '1.9×';
    }
  }

  Future<void> _save() async {
    if (!_isValid) {
      HapticFeedback.vibrate();
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);
    final initialProfile = widget.profile;

    final updatedProfile = initialProfile.copyWith(
      name: _nameCtrl.text.trim(),
      gender: _selectedGender,
      dateOfBirth: _selectedDob,
      heightCm: _parsedHeight,
      weightKg: _parsedWeight,
      activityLevel: _selectedActivityLevel,
    );

    ref.read(userProfileProvider.notifier).state = updatedProfile;

    if ((_parsedWeight - initialProfile.weightKg).abs() > 0.05) {
      ref.read(weightLogProvider.notifier).addWeightLog(
            _parsedWeight,
            date: DateTime.now(),
          );
    }

    final currentUser = ref.read(currentUserProvider);
    if (currentUser != null) {
      try {
        await ref.read(profileServiceProvider).saveProfile(
              userId: currentUser.id,
              profile: updatedProfile,
              dateOfBirth: _selectedDob,
            );
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'profile.changesSaved'.tr(),
          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        backgroundColor: const Color(0xFF1E241E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isId = context.locale.languageCode == 'id';

    final bgColor = isDark ? AppColors.darkBg : const Color(0xFFF9F9F8);
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final dividerColor =
        isDark ? const Color(0xFF283028) : const Color(0xFFEFEFEF);
    final pillTrackColor =
        isDark ? AppColors.darkSurfaceAlt : const Color(0xFFF3F3F2);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF1A1A1A);
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF8A8A8A);
    final brandAccent = isDark ? AppColors.accent : const Color(0xFF2E6319);

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.88,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF2D352D)
                  : const Color(0xFFD6D6D4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Apple-style Header (Cancel · Title · Save)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'profile.cancel'.tr(),
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w400,
                      color: textSecondary,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    'profile.editPersonalInfo'.tr(),
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: brandAccent,
                          ),
                        )
                      : Text(
                          isId ? 'Simpan' : 'Save',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: brandAccent,
                          ),
                        ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.5, color: dividerColor),

          // Scrollable Form
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── SECTION 1: IDENTITAS ──
                  _InsetSectionLabel(
                    text: 'profile.editGroupIdentity'.tr().toUpperCase(),
                    textSecondary: textSecondary,
                  ),
                  _StackedInputField(
                    label: isId ? 'Nama Lengkap' : 'Full Name',
                    controller: _nameCtrl,
                    focusNode: _nameFocus,
                    hintText: isId
                        ? 'Masukkan nama lengkap'
                        : 'Enter your full name',
                    errorText: _nameError,
                    fieldBg: cardColor,
                    borderColor: dividerColor,
                    focusColor: brandAccent,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                  const SizedBox(height: 14),

                  Text(
                    'profile.gender'.tr(),
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: pillTrackColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: dividerColor,
                        width: 0.9,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _GenderSegmentOption(
                            label: 'profile.genderMale'.tr(),
                            isSelected: _selectedGender == Gender.male,
                            isDark: isDark,
                            cardColor: cardColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _selectedGender = Gender.male,
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: _GenderSegmentOption(
                            label: 'profile.genderFemale'.tr(),
                            isSelected: _selectedGender == Gender.female,
                            isDark: isDark,
                            cardColor: cardColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _selectedGender = Gender.female,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  Text(
                    'onboarding.dobTitle'.tr(),
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _pickDateOfBirth,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: dividerColor,
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${DateFormat('d MMMM yyyy').format(_selectedDob)} · ${_derivedAge}th',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 15,
                            color: textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // ── SECTION 2: METRIK TUBUH ──
                  _InsetSectionLabel(
                    text: 'profile.editGroupBody'.tr().toUpperCase(),
                    textSecondary: textSecondary,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _StackedInputField(
                          label: 'profile.height'.tr(),
                          controller: _heightCtrl,
                          focusNode: _heightFocus,
                          hintText: '175',
                          suffixText: 'cm',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          errorText: _heightError,
                          fieldBg: cardColor,
                          borderColor: dividerColor,
                          focusColor: brandAccent,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StackedInputField(
                          label: 'profile.weight'.tr(),
                          controller: _weightCtrl,
                          focusNode: _weightFocus,
                          hintText: '70.0',
                          suffixText: 'kg',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          errorText: _weightError,
                          fieldBg: cardColor,
                          borderColor: dividerColor,
                          focusColor: brandAccent,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // ── SECTION 3: AKTIVITAS ──
                  _InsetSectionLabel(
                    text: 'profile.editGroupActivity'.tr().toUpperCase(),
                    textSecondary: textSecondary,
                  ),
                  _InsetCard(
                    cardColor: cardColor,
                    dividerColor: dividerColor,
                    children: [
                      for (int i = 0; i < ActivityLevel.values.length; i++) ...[
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                              () => _selectedActivityLevel =
                                  ActivityLevel.values[i],
                            );
                          },
                          borderRadius: BorderRadius.vertical(
                            top: i == 0
                                ? const Radius.circular(10)
                                : Radius.zero,
                            bottom: i == ActivityLevel.values.length - 1
                                ? const Radius.circular(10)
                                : Radius.zero,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _activityLevelLabel(
                                      ActivityLevel.values[i],
                                    ),
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: _selectedActivityLevel ==
                                              ActivityLevel.values[i]
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  _activityMultiplier(ActivityLevel.values[i]),
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 18,
                                  child: _selectedActivityLevel ==
                                          ActivityLevel.values[i]
                                      ? Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                          color: brandAccent,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (i < ActivityLevel.values.length - 1)
                          _HairlineDivider(dividerColor: dividerColor),
                      ],
                    ],
                  ),

                  const SizedBox(height: 22),

                  // Bottom Save Button (clean crisp corners)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark
                            ? AppColors.accent
                            : const Color(0xFF1B3D22),
                        foregroundColor: isDark
                            ? const Color(0xFF0F1410)
                            : Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isSaving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: isDark
                                    ? const Color(0xFF0F1410)
                                    : Colors.white,
                              ),
                            )
                          : Text(
                              'profile.saveChanges'.tr(),
                              style: GoogleFonts.inter(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const KeyboardInsetSpacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── MINIMALIST SHARED INSET COMPONENTS ──────────────────────────────────────

class _InsetSectionLabel extends StatelessWidget {
  const _InsetSectionLabel({
    required this.text,
    required this.textSecondary,
  });

  final String text;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: textSecondary,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _InsetCard extends StatelessWidget {
  const _InsetCard({
    required this.cardColor,
    required this.dividerColor,
    required this.children,
  });

  final Color cardColor;
  final Color dividerColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: dividerColor, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _HairlineDivider extends StatelessWidget {
  const _HairlineDivider({required this.dividerColor});

  final Color dividerColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 14),
      child: Divider(height: 1, thickness: 0.5, color: dividerColor),
    );
  }
}

class _MinimalInfoRow extends StatelessWidget {
  const _MinimalInfoRow({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13.5),
        child: Row(
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: textSecondary.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _StackedInputField extends StatelessWidget {
  const _StackedInputField({
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.fieldBg,
    required this.borderColor,
    required this.focusColor,
    required this.textPrimary,
    required this.textSecondary,
    this.suffixText,
    this.keyboardType,
    this.errorText,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final Color fieldBg;
  final Color borderColor;
  final Color focusColor;
  final Color textPrimary;
  final Color textSecondary;
  final String? suffixText;
  final TextInputType? keyboardType;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final activeBorderColor = errorText != null
        ? AppColors.danger
        : (focusNode.hasFocus ? focusColor : borderColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => focusNode.requestFocus(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: activeBorderColor,
                width: (focusNode.hasFocus || errorText != null) ? 1.2 : 0.9,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    keyboardType: keyboardType,
                    scrollPadding: const EdgeInsets.only(
                      bottom: 80.0,
                      top: 20.0,
                    ),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: textPrimary,
                    ),
                    decoration: InputDecoration(
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      hintText: hintText,
                      hintStyle: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: textSecondary.withValues(alpha: 0.6),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                    ),
                  ),
                ),
                if (suffixText != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    suffixText!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.danger,
            ),
          ),
        ],
      ],
    );
  }
}

class _GenderSegmentOption extends StatelessWidget {
  const _GenderSegmentOption({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.cardColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool isDark;
  final Color cardColor;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppColors.darkSurface : cardColor)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          boxShadow: isSelected && !isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? textPrimary : textSecondary,
          ),
        ),
      ),
    );
  }
}
