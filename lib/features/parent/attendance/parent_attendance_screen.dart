import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/core/config/attendance_status_config.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/app_empty_state.dart';
import 'package:skoolzstar/core/widgets/loading_view.dart';
import 'package:skoolzstar/core/widgets/status_pill.dart';
import 'package:skoolzstar/data/models/parent/child_attendance_record.dart';
import 'package:skoolzstar/features/parent/attendance/parent_attendance_cubit.dart';

/// Visual style of one attendance status.
({String label, IconData icon, Color color, Color soft}) attendanceStyle(
  String status,
) => switch (status) {
  AttendanceStatusConfig.present => (
    label: 'Present',
    icon: Icons.check_circle_rounded,
    color: AppColors.success,
    soft: AppColors.successSoft,
  ),
  AttendanceStatusConfig.late => (
    label: 'Late',
    icon: Icons.schedule_rounded,
    color: AppColors.warning,
    soft: AppColors.warningSoft,
  ),
  AttendanceStatusConfig.excused => (
    label: 'Excused',
    icon: Icons.event_available_rounded,
    color: AppColors.info,
    soft: AppColors.infoSoft,
  ),
  AttendanceStatusConfig.absent => (
    label: 'Absent',
    icon: Icons.cancel_rounded,
    color: AppColors.danger,
    soft: AppColors.dangerSoft,
  ),
  _ => (
    label: 'Not recorded',
    icon: Icons.help_outline_rounded,
    color: AppColors.textSecondary,
    soft: AppColors.surfaceMuted,
  ),
};

class ParentAttendanceScreen extends StatelessWidget {
  const ParentAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ParentAttendanceCubit, ParentAttendanceState>(
      builder: (context, state) => switch (state) {
        ParentAttendanceInitial() ||
        ParentAttendanceLoading() => const LoadingView(),
        ParentAttendanceError(:final message) => ErrorView(
          message: message,
          onRetry: () => context.read<ParentAttendanceCubit>().load(),
        ),
        ParentAttendanceLoaded() => _Loaded(state: state),
      },
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.state});

  final ParentAttendanceLoaded state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ParentAttendanceCubit>();
    final counts = cubit.counts();
    final records = cubit.visible();

    return RefreshIndicator(
      color: context.brand.primary,
      onRefresh: () async {
        final error = await cubit.refresh();
        if (error != null && context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(error)));
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Attendance', style: AppTextStyles.displayMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Session attendance for ${state.child.name}',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              OutlinedButton(
                onPressed: () => context.pushNamed(AppRoutes.parentLeave),
                child: const Text('Request leave'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Summary(
            counts: counts,
            filter: state.filter,
            onFilter: cubit.setFilter,
          ),
          const SizedBox(height: AppSpacing.md),
          if (records.isEmpty)
            AppCard(
              child: AppEmptyState(
                icon: Icons.fact_check_outlined,
                title: state.records.isEmpty
                    ? 'No attendance yet'
                    : 'Nothing matches this filter',
                subtitle: state.records.isEmpty
                    ? "Attendance appears here once the teacher marks "
                          "${state.child.name}'s sessions."
                    : 'Clear the filter to see every record.',
                compact: true,
              ),
            )
          else
            for (final r in records) _RecordRow(record: r),
        ],
      ),
    );
  }
}

/// Dark summary card: attendance ring plus the four counts. Each count is
/// also the list filter (tap again to clear), as the stat tiles were.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.counts,
    required this.filter,
    required this.onFilter,
  });

  final AttendanceCounts counts;
  final String filter;
  final ValueChanged<String> onFilter;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final rate = counts.attendance;

    Widget cell(String value, String label, String status) => Expanded(
      child: _SummaryCell(
        value: value,
        label: label,
        selected: filter == status,
        onTap: () => onFilter(status),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: brand.primary,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
      ),
      child: Row(
        children: [
          _Ring(percent: rate.percent),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    cell('${counts.total}', 'Sessions', ''),
                    cell(
                      '${counts.present}',
                      'Present',
                      AttendanceStatusConfig.present,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    cell(
                      '${counts.late}',
                      'Late',
                      AttendanceStatusConfig.late,
                    ),
                    cell(
                      '${counts.absent}',
                      'Absent',
                      AttendanceStatusConfig.absent,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.percent});

  /// `null` when nothing is marked yet.
  final int? percent;

  static const double _size = 84;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Semantics(
      label: percent == null
          ? 'Attendance: no marked sessions yet'
          : 'Attendance $percent percent',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: _size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: (percent ?? 0) / 100,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: brand.onPrimaryAccent,
              backgroundColor: brand.primaryRaised,
            ),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    percent == null ? '—' : '$percent%',
                    style: AppTextStyles.headingLarge.copyWith(
                      color: brand.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String value;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: AppTextStyles.statNumber.copyWith(
                    color: selected ? brand.onPrimaryAccent : brand.onPrimary,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  color: selected
                      ? brand.onPrimaryAccent
                      : brand.onPrimaryMuted,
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

/// One session: date column, class + time, outlined status pill.
class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record});

  final ChildAttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final style = attendanceStyle(record.status);
    final time = record.startTime.isEmpty
        ? ''
        : '${record.startTime} – ${record.endTime}';
    final title = record.className.isNotEmpty
        ? record.className
        : record.subjectName;
    final details = [
      time,
      if (record.className.isNotEmpty) record.subjectName,
    ].where((e) => e.isNotEmpty).join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DateColumn(date: record.date),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title.isNotEmpty)
                  Text(title, style: AppTextStyles.titleMedium),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    details,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (record.remarks != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    record.remarks!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusPill(label: style.label, color: style.color),
        ],
      ),
    );
  }
}

/// "30 / NOV" stacked; the year is added when it is not the current one.
class _DateColumn extends StatelessWidget {
  const _DateColumn({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final sameYear = date.year == DateTime.now().year;
    final month = DateFormat(sameYear ? 'MMM' : "MMM ''yy").format(date);
    return SizedBox(
      width: 48,
      child: Column(
        children: [
          Text('${date.day}', style: AppTextStyles.statNumber),
          const SizedBox(height: 2),
          Text(
            month.toUpperCase(),
            maxLines: 1,
            style: AppTextStyles.eyebrow.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
