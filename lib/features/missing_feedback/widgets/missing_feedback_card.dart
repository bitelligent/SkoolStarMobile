import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/icon_tile.dart';

/// Home reminder: how many students still wait for feedback.
class MissingFeedbackCard extends StatelessWidget {
  const MissingFeedbackCard({
    required this.count,
    required this.onTap,
    super.key,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          const IconTile(
            icon: Icons.rate_review_outlined,
            background: AppColors.warningSoft,
            foreground: AppColors.warning,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Missing feedback', style: AppTextStyles.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '$count ${count == 1 ? 'student' : 'students'} · last 7 days',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.iconSubtle),
        ],
      ),
    );
  }
}
