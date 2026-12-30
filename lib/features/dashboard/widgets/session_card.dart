import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/data/models/class_group.dart';
import 'package:skoolzstar/data/models/session_model.dart';
import 'package:skoolzstar/data/models/subject_model.dart';

/// Session card used across Dashboard and Schedule: a time column, a hairline,
/// the subjects as a serif title, class tags and an optional date / live
/// line. A live session gets the accent border. The whole card is tappable.
class SessionCard extends StatelessWidget {
  const SessionCard({
    required this.session,
    required this.subjects,
    required this.classes,
    required this.onTap,
    this.showDate = true,
    super.key,
  });

  final Session session;
  final List<Subject> subjects;
  final List<ClassGroup> classes;
  final VoidCallback onTap;
  final bool showDate;

  /// Class tags shown before the rest collapse into "+N more".
  static const int maxClassTags = 3;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final subjectNames = subjects
        .where((s) => session.subjectIds.contains(s.id))
        .map((s) => s.name)
        .toSet() // the same subject can exist once per class
        .toList();
    final classNames = classes
        .where((c) => session.classIds.contains(c.id))
        .map((c) => c.name)
        .toList();
    final hidden = classNames.length - maxClassTags;
    final live = session.isLive;
    final radius = BorderRadius.circular(AppRadius.xl);

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: live ? brand.secondary : AppColors.border,
          width: live ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TimeColumn(start: session.startTime, end: session.endTime),
                const VerticalDivider(width: AppSpacing.xl),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              subjectNames.isEmpty
                                  ? 'Session'
                                  : subjectNames.join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.headingSmall,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.iconSubtle,
                          ),
                        ],
                      ),
                      if (classNames.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final name in classNames.take(maxClassTags))
                              _Tag(label: name),
                            if (hidden > 0)
                              _Tag(label: '+$hidden more', emphasised: true),
                          ],
                        ),
                      ],
                      if (showDate) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          DateFormat('EEE, MMM d, y').format(session.date),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (live) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Live now',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sand class tag; [emphasised] is the dark "+N more" tag.
class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.emphasised = false});

  final String label;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: emphasised ? brand.primary : AppColors.avatarFill,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelMedium.copyWith(
          color: emphasised ? brand.onPrimaryAccent : AppColors.textPrimary,
          fontWeight: emphasised ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({required this.start, required this.end});

  final String start;
  final String end;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _TimeText(value: start, style: AppTextStyles.statSmall),
          const SizedBox(height: 2),
          _TimeText(
            value: end,
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the time on a single line and scales it down to fit when the
/// container is narrower than its natural width (big text-scale,
/// wider digit fonts, longer formats like `12:34 PM`, etc.).
class _TimeText extends StatelessWidget {
  const _TimeText({required this.value, required this.style});

  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Text(
        value,
        softWrap: false,
        maxLines: 1,
        overflow: TextOverflow.visible,
        style: style,
      ),
    );
  }
}
