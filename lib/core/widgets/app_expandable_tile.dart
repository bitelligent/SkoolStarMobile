import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// Field-style tile that opens to a list. The list scrolls inside the tile
/// once it is taller than [maxListHeight], so a long one never takes over the
/// screen. The parent owns [expanded].
class AppExpandableTile extends StatelessWidget {
  const AppExpandableTile({
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.children,
    this.count = 0,
    this.maxListHeight = 290,
    super.key,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  /// How many are picked; shown as a badge when above zero.
  final int count;

  /// The default cuts the fifth row in half, a hint that there is more.
  final double maxListHeight;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final canOpen = children.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          Semantics(
            button: canOpen,
            expanded: canOpen ? expanded : null,
            child: InkWell(
              onTap: canOpen ? onToggle : null,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: count > 0
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: brand.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '$count',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: brand.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    if (canOpen) ...[
                      const SizedBox(width: AppSpacing.sm),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 160),
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.iconSubtle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: expanded && canOpen
                ? ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxListHeight),
                    child: Scrollbar(
                      child: ListView.separated(
                        primary: false,
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.sm,
                          0,
                          AppSpacing.sm,
                          AppSpacing.sm,
                        ),
                        itemCount: children.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (_, i) => children[i],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
