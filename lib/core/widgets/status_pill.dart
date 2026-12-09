import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// Small outlined pill (eg. "Present", or a "Math" tag next to a name).
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    this.icon,
    this.color,
    this.backgroundColor,
    this.dense = false,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? backgroundColor;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.brand.primary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? AppSpacing.sm : AppSpacing.md,
        vertical: dense ? 4 : 6,
      ),
      // Outline style: the status colour carries the meaning, the fill stays
      // quiet unless a caller asks for one.
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 13 : 15, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
