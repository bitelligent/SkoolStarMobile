import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// "Take photo · Gallery · Files" buttons, shown wherever homework files are
/// added. All are disabled while [enabled] is false.
class AppUploadSources extends StatelessWidget {
  const AppUploadSources({
    required this.enabled,
    required this.onCamera,
    required this.onGallery,
    required this.onFiles,
    super.key,
  });

  final bool enabled;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onFiles;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, (icon, label, onPressed)) in [
          (Icons.photo_camera_rounded, 'Take photo', onCamera),
          (Icons.photo_library_rounded, 'Gallery', onGallery),
          (Icons.attach_file_rounded, 'Files', onFiles),
        ].indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: OutlinedButton(
              onPressed: enabled ? onPressed : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: context.brand.primary,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 22),
                  const SizedBox(height: 4),
                  Text(label, style: AppTextStyles.labelMedium),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Row showing a single uploaded file (icon, name, size, remove button).
class AppFileTile extends StatelessWidget {
  const AppFileTile({
    required this.fileName,
    required this.sizeKb,
    required this.onRemove,
    super.key,
  });

  final String fileName;
  final int sizeKb;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(
              Icons.description_rounded,
              color: AppColors.danger,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSmall,
                ),
                Text(
                  '$sizeKb KB',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.iconSubtle,
            ),
          ),
        ],
      ),
    );
  }
}
