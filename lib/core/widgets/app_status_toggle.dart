import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';

/// Three-way attendance choice — Present / Absent / Late — as separate
/// outlined pills. The chosen one fills with its status colour.
class AppAttendanceToggle extends StatelessWidget {
  const AppAttendanceToggle({
    required this.value,
    required this.onChanged,
    this.labels = const AppAttendanceLabels(),
    this.compact = false,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final AppAttendanceLabels labels;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final items = <(_StatusVariant, String, String, IconData, Color)>[
      (
        _StatusVariant.present,
        'present',
        labels.present,
        Icons.check_rounded,
        AppColors.success,
      ),
      (
        _StatusVariant.absent,
        'absent',
        labels.absent,
        Icons.close_rounded,
        AppColors.danger,
      ),
      (
        _StatusVariant.late,
        'late',
        labels.late,
        Icons.schedule_rounded,
        AppColors.warning,
      ),
    ];

    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      spacing: AppSpacing.sm,
      children: items
          .map(
            (it) => _StatusSegment(
              statusId: it.$2,
              label: it.$3,
              icon: it.$4,
              color: it.$5,
              active: value == it.$2,
              compact: compact,
              onTap: () => onChanged(it.$2),
            ),
          )
          .toList(),
    );
  }
}

class AppAttendanceLabels {
  const AppAttendanceLabels({
    this.present = 'Present',
    this.absent = 'Absent',
    this.late = 'Late',
  });
  final String present;
  final String absent;
  final String late;
}

enum _StatusVariant { present, absent, late }

class _StatusSegment extends StatelessWidget {
  const _StatusSegment({
    required this.statusId,
    required this.label,
    required this.icon,
    required this.color,
    required this.active,
    required this.onTap,
    required this.compact,
  });

  final String statusId;
  final String label;
  final IconData icon;
  final Color color;
  final bool active;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = active ? AppColors.textOnPrimary : color;
    final child = Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 40),
          padding: EdgeInsets.symmetric(
            vertical: compact ? 7 : 8,
            horizontal: compact ? AppSpacing.md : AppSpacing.sm,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: active ? color : AppColors.border),
          ),
          // Scales the label down when a third of the row is too narrow
          // (small phones, large text) instead of overflowing.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: compact
                ? Icon(icon, size: 16, color: fg)
                : Text(
                    label,
                    maxLines: 1,
                    style: AppTextStyles.labelLarge.copyWith(color: fg),
                  ),
          ),
        ),
      ),
    );

    return compact ? child : Expanded(child: child);
  }
}
