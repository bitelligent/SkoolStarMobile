import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/app_chip.dart';
import 'package:skoolzstar/core/widgets/app_empty_state.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/app_stat_tile.dart';
import 'package:skoolzstar/core/widgets/app_status_toggle.dart';
import 'package:skoolzstar/core/widgets/avatar_circle.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_cubit.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_state.dart';

/// Second tab — full-width attendance with 3-way pill controls per student
/// and summary tiles at the top.
class AttendanceTab extends StatelessWidget {
  const AttendanceTab({required this.state, super.key});

  final SessionDetailLoaded state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SessionDetailCubit>();
    final students = cubit.filteredStudents();

    final filterChips = <AppChipOption>[
      const AppChipOption(id: '', label: 'All'),
      for (final c in state.classes.where(
        (c) => state.session.classIds.contains(c.id),
      ))
        AppChipOption(
          id: c.id,
          label: c.name,
          icon: Icons.groups_rounded,
          color: AppColors.accentIndigo,
        ),
    ];

    var present = 0;
    var absent = 0;
    var late = 0;
    for (final v in state.attendance.values) {
      if (v == 'present') present++;
      if (v == 'absent') absent++;
      if (v == 'late') late++;
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppStatTile(
                      value: '$present',
                      label: 'Present',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppStatTile(
                      value: '$absent',
                      label: 'Absent',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppStatTile(
                      value: '$late',
                      label: 'Late',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppSearchField(
                hint: 'Search students',
                onChanged: cubit.setStudentSearch,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppChipRow(
                options: filterChips,
                selectedId: state.activeClassFilter.isEmpty
                    ? ''
                    : state.activeClassFilter,
                onSelect: (id) => cubit.setClassFilter(id ?? ''),
              ),
              const SizedBox(height: AppSpacing.md),
              if (students.isEmpty)
                const AppCard(
                  child: AppEmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'No students match',
                    compact: true,
                  ),
                )
              else
                ...students.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _AttendanceRow(
                      name: '${s.firstName} ${s.lastName}',
                      classGroupName: state.classes
                          .where((c) => c.id == s.classGroupId)
                          .map((c) => c.name)
                          .firstOrNull,
                      rollNo: s.rollNo,
                      status: state.attendance[s.id] ?? 'unmarked',
                      onStatus: (status) => cubit.setStatus(s.id, status),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Fixed action bar on the ivory page, split off by a hairline.
        Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: PrimaryButton(
            label: 'Submit Attendance',
            isLoading: state.attendanceSubmitting,
            onPressed: () async {
              final ok = await cubit.submitAttendance();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok ? 'Attendance submitted' : cubit.lastActionError,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow({
    required this.name,
    required this.rollNo,
    required this.classGroupName,
    required this.status,
    required this.onStatus,
  });

  final String name;
  final String rollNo;
  final String? classGroupName;
  final String status;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarCircle(name: name, size: 44),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (rollNo.isNotEmpty) 'Roll $rollNo',
                        if (classGroupName != null) classGroupName!,
                      ].join(' · '),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppAttendanceToggle(value: status, onChanged: onStatus),
        ],
      ),
    );
  }
}
