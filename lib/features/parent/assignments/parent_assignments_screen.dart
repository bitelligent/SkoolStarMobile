import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/app_empty_state.dart';
import 'package:skoolzstar/core/widgets/app_stat_tile.dart';
import 'package:skoolzstar/core/widgets/brand_marks.dart';
import 'package:skoolzstar/core/widgets/loading_view.dart';
import 'package:skoolzstar/core/widgets/status_pill.dart';
import 'package:skoolzstar/data/models/parent/child_assignment.dart';
import 'package:skoolzstar/features/parent/assignments/assignment_detail_sheet.dart';
import 'package:skoolzstar/features/parent/assignments/hand_in/hand_in_sheet.dart';
import 'package:skoolzstar/features/parent/assignments/parent_assignments_cubit.dart';

/// Visual style of an assignment's status.
({String label, IconData icon, Color color, Color soft}) assignmentStyle(
  AssignmentStatus status,
) => switch (status) {
  AssignmentStatus.completed => (
    label: 'Completed',
    icon: Icons.check_circle_rounded,
    color: AppColors.success,
    soft: AppColors.successSoft,
  ),
  AssignmentStatus.graded => (
    label: 'Graded',
    icon: Icons.grading_rounded,
    color: AppColors.accentIndigo,
    soft: AppColors.accentIndigoSoft,
  ),
  AssignmentStatus.overdue => (
    label: 'Overdue',
    icon: Icons.error_rounded,
    color: AppColors.danger,
    soft: AppColors.dangerSoft,
  ),
  AssignmentStatus.pending => (
    label: 'Pending',
    icon: Icons.pending_rounded,
    color: AppColors.warning,
    soft: AppColors.warningSoft,
  ),
};

/// Opens the hand-in form and, once the homework went in, shows it as
/// handed in right away.
Future<void> _handIn(BuildContext context, ChildAssignment a) async {
  final cubit = context.read<ParentAssignmentsCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final at = await showHandInSheet(context, assignment: a);
  if (at == null) return;
  cubit.markHandedIn(a.id, at);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text('Homework handed in.')));
}

class ParentAssignmentsScreen extends StatelessWidget {
  const ParentAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ParentAssignmentsCubit, ParentAssignmentsState>(
      builder: (context, state) => switch (state) {
        ParentAssignmentsInitial() ||
        ParentAssignmentsLoading() => const LoadingView(),
        ParentAssignmentsError(:final message) => ErrorView(
          message: message,
          onRetry: () => context.read<ParentAssignmentsCubit>().load(),
        ),
        ParentAssignmentsLoaded() => _Loaded(state: state),
      },
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.state});

  final ParentAssignmentsLoaded state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ParentAssignmentsCubit>();
    final counts = cubit.counts();
    final items = cubit.visible();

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
          Text('Assignments', style: AppTextStyles.displayMedium),
          const SizedBox(height: 2),
          Text(
            'Homework and tasks for ${state.child.name}',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: AppStatTile(
                  value: '${counts.total}',
                  label: 'Total',
                  selected: state.filter == AssignmentFilter.all,
                  onTap: () => cubit.setFilter(AssignmentFilter.all),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppStatTile(
                  value: '${counts.completed}',
                  label: 'Completed',
                  selected: state.filter == AssignmentFilter.completed,
                  onTap: () => cubit.setFilter(AssignmentFilter.completed),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppStatTile(
                  value: '${counts.pending}',
                  label: 'Pending',
                  selected: state.filter == AssignmentFilter.pending,
                  onTap: () => cubit.setFilter(AssignmentFilter.pending),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            AppCard(
              child: AppEmptyState(
                icon: Icons.assignment_outlined,
                title: state.items.isEmpty
                    ? 'No assignments'
                    : 'Nothing matches this filter',
                subtitle: state.items.isEmpty
                    ? "Homework from teachers will appear here."
                    : 'Clear the filter to see every assignment.',
                compact: true,
              ),
            )
          else
            for (final a in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _AssignmentCard(
                  assignment: a,
                  now: cubit.now,
                  onTap: () => showAssignmentDetail(
                    context,
                    assignment: a,
                    now: cubit.now,
                    onHandIn: () => _handIn(context, a),
                  ),
                  onHandIn: () => _handIn(context, a),
                ),
              ),
        ],
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({
    required this.assignment,
    required this.now,
    required this.onTap,
    required this.onHandIn,
  });

  final ChildAssignment assignment;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onHandIn;

  @override
  Widget build(BuildContext context) {
    final status = assignment.statusAt(now);
    final style = assignmentStyle(status);
    final a = assignment;
    final radius = BorderRadius.circular(AppRadius.xl);
    // Work still waiting on the child gets the accent border.
    final needsAction =
        status == AssignmentStatus.pending ||
        status == AssignmentStatus.overdue;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: switch (status) {
            AssignmentStatus.overdue => AppColors.danger,
            AssignmentStatus.pending => context.brand.secondary,
            _ => AppColors.border,
          },
          width: needsAction ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      a.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headingSmall,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (a.isGraded)
                    Text(
                      '${a.marks}/${a.maxMarks}',
                      style: AppTextStyles.headingLarge,
                    )
                  else
                    StatusPill(label: style.label, color: style.color),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                [
                  if (a.className.isNotEmpty) a.className,
                  if (a.sessionDate != null)
                    DateFormat('d MMM y').format(a.sessionDate!),
                ].join(' · '),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (a.description.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  a.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium,
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                [
                  'Due ${DateFormat('d MMM y, h:mm a').format(a.deadline)}',
                  if (!a.isGraded) 'out of ${a.maxMarks}',
                ].join(' · '),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (a.feedback != null && a.feedback!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _TeacherNote(text: a.feedback!),
              ],
              if (!a.isCompleted) ...[
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: onHandIn,
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: const Text('Hand in'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The teacher's comment: a sand panel led by the brand star.
class _TeacherNote extends StatelessWidget {
  const _TeacherNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: BrandStar(size: 12, color: context.brand.secondary),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
