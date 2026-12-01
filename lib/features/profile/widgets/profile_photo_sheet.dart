import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/profile_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/profile_provider.dart';

/// Shared bottom sheet and upload actions for changing or removing the user's
/// profile picture directly from Profile or Personal Information screens.
class ProfilePhotoSheet {
  ProfilePhotoSheet._();

  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    required ValueChanged<bool> onUploadingChanged,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkSurface : Colors.white;
    final dividerColor =
        isDark ? const Color(0xFF283028) : const Color(0xFFEFEFEF);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF1A1A1A);
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF8A8A8A);
    final profile = ref.read(userProfileProvider);
    final hasPhoto =
        profile.avatarUrl != null && profile.avatarUrl!.trim().isNotEmpty;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            18,
            10,
            18,
            24 + MediaQuery.paddingOf(sheetCtx).bottom,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'profile.changeProfilePhoto'.tr(),
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceAlt
                      : const Color(0xFFF9F9F8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: dividerColor, width: 0.8),
                ),
                child: Column(
                  children: [
                    _PhotoActionRow(
                      icon: Icons.photo_library_outlined,
                      label: 'profile.chooseFromGallery'.tr(),
                      color: textPrimary,
                      iconColor: textSecondary,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _pickAndUploadImage(
                          context,
                          ref,
                          source: ImageSource.gallery,
                          onUploadingChanged: onUploadingChanged,
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 48),
                      child: Divider(
                        height: 1,
                        thickness: 0.5,
                        color: dividerColor,
                      ),
                    ),
                    _PhotoActionRow(
                      icon: Icons.camera_alt_outlined,
                      label: 'profile.takePhoto'.tr(),
                      color: textPrimary,
                      iconColor: textSecondary,
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _pickAndUploadImage(
                          context,
                          ref,
                          source: ImageSource.camera,
                          onUploadingChanged: onUploadingChanged,
                        );
                      },
                    ),
                    if (hasPhoto) ...[
                      Padding(
                        padding: const EdgeInsets.only(left: 48),
                        child: Divider(
                          height: 1,
                          thickness: 0.5,
                          color: dividerColor,
                        ),
                      ),
                      _PhotoActionRow(
                        icon: Icons.delete_outline_rounded,
                        label: 'profile.removePhoto'.tr(),
                        color: AppColors.danger,
                        iconColor: AppColors.danger,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _removePhoto(
                            context,
                            ref,
                            onUploadingChanged: onUploadingChanged,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Future<void> _pickAndUploadImage(
    BuildContext context,
    WidgetRef ref, {
    required ImageSource source,
    required ValueChanged<bool> onUploadingChanged,
  }) async {
    HapticFeedback.selectionClick();
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (picked == null || !context.mounted) return;

      final bytes = await picked.readAsBytes();
      if (bytes.length > ProfileService.maxAvatarSizeBytes) {
        if (context.mounted) {
          _showSnack(context, 'profile.fileTooLarge'.tr(), isError: true);
        }
        return;
      }

      final ext = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';

      if (!ProfileService.allowedAvatarExtensions.contains(ext)) {
        if (context.mounted) {
          _showSnack(
            context,
            'profile.unsupportedFileType'.tr(),
            isError: true,
          );
        }
        return;
      }

      onUploadingChanged(true);

      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) {
        onUploadingChanged(false);
        return;
      }

      final profileService = ref.read(profileServiceProvider);
      final currentProfile = ref.read(userProfileProvider);
      final oldAvatarUrl = currentProfile.avatarUrl;

      final newAvatarUrl = await profileService.uploadAvatar(
        userId: currentUser.id,
        bytes: bytes,
        fileExtension: ext,
      );

      await profileService.updateAvatarUrl(
        userId: currentUser.id,
        avatarUrl: newAvatarUrl,
      );

      ref.read(userProfileProvider.notifier).state =
          ref.read(userProfileProvider).copyWith(avatarUrl: newAvatarUrl);

      if (oldAvatarUrl != null &&
          oldAvatarUrl.isNotEmpty &&
          oldAvatarUrl != newAvatarUrl) {
        try {
          await profileService.deleteAvatarFile(
            oldAvatarUrl,
            userId: currentUser.id,
          );
        } catch (_) {}
      }

      onUploadingChanged(false);
      if (context.mounted) {
        _showSnack(context, 'profile.photoUpdated'.tr());
      }
    } catch (_) {
      onUploadingChanged(false);
      if (context.mounted) {
        _showSnack(context, 'profile.photoUploadFailed'.tr(), isError: true);
      }
    }
  }

  static Future<void> _removePhoto(
    BuildContext context,
    WidgetRef ref, {
    required ValueChanged<bool> onUploadingChanged,
  }) async {
    final profile = ref.read(userProfileProvider);
    final oldAvatarUrl = profile.avatarUrl;
    if (oldAvatarUrl == null || oldAvatarUrl.isEmpty) return;

    onUploadingChanged(true);
    try {
      final currentUser = ref.read(currentUserProvider);
      if (currentUser != null) {
        final profileService = ref.read(profileServiceProvider);
        try {
          await profileService.deleteAvatarFile(
            oldAvatarUrl,
            userId: currentUser.id,
          );
        } catch (_) {}
        await profileService.updateAvatarUrl(
          userId: currentUser.id,
          avatarUrl: null,
        );
      }

      ref.read(userProfileProvider.notifier).state =
          ref.read(userProfileProvider).copyWith(clearAvatarUrl: true);

      onUploadingChanged(false);
      if (context.mounted) {
        _showSnack(context, 'profile.photoRemoved'.tr());
      }
    } catch (_) {
      onUploadingChanged(false);
      if (context.mounted) {
        _showSnack(context, 'profile.photoUploadFailed'.tr(), isError: true);
      }
    }
  }

  static void _showSnack(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        backgroundColor: isError ? AppColors.danger : const Color(0xFF1E241E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _PhotoActionRow extends StatelessWidget {
  const _PhotoActionRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13.5),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
