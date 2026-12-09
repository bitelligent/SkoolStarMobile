import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// Solid primary button used throughout the app (eg. Submit Attendance,
/// Assign Homework): a 52pt navy pill.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (isLoading)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation(AppColors.textOnPrimary),
            ),
          )
        else ...[
          if (icon != null) ...[
            Icon(icon, color: AppColors.textOnPrimary, size: 20),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
          ),
        ],
      ],
    );

    final button = Material(
      color: onPressed == null
          ? context.brand.primary.withValues(alpha: 0.35)
          : context.brand.primary,
      shape: const StadiumBorder(),
      elevation: 0,
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: child,
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Outlined navy pill (eg. "View", "Review", "Mark All Present"); 44pt tall,
/// 38pt when [dense].
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = false,
    this.dense = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expanded;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, color: context.brand.primary, size: 18),
          const SizedBox(width: AppSpacing.sm),
        ],
        Text(
          label,
          style: (dense ? AppTextStyles.labelMedium : AppTextStyles.titleSmall)
              .copyWith(color: context.brand.primary),
        ),
      ],
    );

    final button = Material(
      color: Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const StadiumBorder(),
        child: Container(
          constraints: BoxConstraints(minHeight: dense ? 38 : 44),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(
            horizontal: dense ? AppSpacing.md : AppSpacing.lg,
          ),
          decoration: ShapeDecoration(
            shape: StadiumBorder(
              side: BorderSide(color: context.brand.primary),
            ),
          ),
          child: child,
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
