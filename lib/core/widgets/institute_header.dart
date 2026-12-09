import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/brand_marks.dart';
import 'package:skoolzstar/data/models/institute_model.dart';

/// Pill-shaped institute badge at the top of the teacher's main screens: the
/// crest, the institute name and its type ("TUITION CENTRE") in gold.
class InstitutePill extends StatelessWidget {
  const InstitutePill({required this.institute, super.key});

  final InstituteInfo institute;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, AppSpacing.lg, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: brand.primary,
              shape: BoxShape.circle,
            ),
            child: const BrandCrest(size: 22, filled: true),
          ),
          const SizedBox(width: AppSpacing.md),
          // Flexible so a long institute name ellipsizes.
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  institute.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium,
                ),
                if (institute.type.isNotEmpty)
                  Text(
                    institute.type.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.eyebrow.copyWith(
                      color: brand.secondaryText,
                      fontSize: 10,
                      letterSpacing: 1.6,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
