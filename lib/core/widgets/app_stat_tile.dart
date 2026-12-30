import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// Compact stat card: a big Outfit number over a label. The selected tile
/// turns primary with an accent label.
/// Place three in a Row with [Expanded] for a stats strip.
class AppStatTile extends StatelessWidget {
  const AppStatTile({
    required this.value,
    required this.label,
    this.caption,
    this.onTap,
    this.selected = false,
    super.key,
  });

  final String value;
  final String label;

  /// Small supporting line under the label, e.g. "11 of 12 classes".
  final String? caption;
  final VoidCallback? onTap;

  /// Marks the tile as the active filter (primary fill) instead of a
  /// separate "showing …" line.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    // Selected = the design's navy tile: light number, gold label.
    final valueColor = selected ? brand.onPrimary : AppColors.textPrimary;
    final labelColor = selected
        ? brand.onPrimaryAccent
        : AppColors.textSecondary;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: selected ? brand.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: selected ? brand.primary : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: AppTextStyles.statNumber.copyWith(color: valueColor),
                ),
              ),
              const SizedBox(height: 4),
              // Three tiles share a row, so a long label shrinks to fit
              // instead of being cut off.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppTextStyles.labelMedium.copyWith(color: labelColor),
                ),
              ),
              if (caption != null)
                Text(
                  caption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: selected
                        ? brand.onPrimaryMuted
                        : AppColors.textTertiary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
