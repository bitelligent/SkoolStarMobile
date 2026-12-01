import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolstar_teacher_module/core/theme/app_colors.dart';
import 'package:skoolstar_teacher_module/core/theme/app_spacing.dart';
import 'package:skoolstar_teacher_module/core/theme/app_text_styles.dart';
import 'package:skoolstar_teacher_module/core/theme/brand_colors.dart';
import 'package:skoolstar_teacher_module/core/utils/pdf_actions.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_card.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_chip.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_dropdown.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_empty_state.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_gradient_hero.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_sheet.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_top_bar.dart';
import 'package:skoolstar_teacher_module/core/widgets/loading_view.dart';
import 'package:skoolstar_teacher_module/core/widgets/primary_button.dart';
import 'package:skoolstar_teacher_module/data/models/parent/child.dart';
import 'package:skoolstar_teacher_module/data/models/parent/progress_report.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';
import 'package:skoolstar_teacher_module/data/repositories/parent/progress_report_repository.dart';
import 'package:skoolstar_teacher_module/features/parent/common/child_gate.dart';
import 'package:skoolstar_teacher_module/features/parent/common/children_cubit.dart';
import 'package:skoolstar_teacher_module/features/parent/progress_report/progress_report_cubit.dart';

/// A child's saved subject progress reports. The subject picks whose report,
/// the period chips show only the periods the school has a report for, and the
/// notes are shown in the app; the PDF is downloaded on demand.
class ProgressReportScreen extends StatelessWidget {
  const ProgressReportScreen({
    this.subject,
    this.save = sharePdfFile,
    super.key,
  });

  /// Subject to start with (the one the parent tapped), if any.
  final StudentSubject? subject;

  /// Save / share the PDF. Replaceable for tests.
  final PdfSaver save;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Progress report'),
      body: ChildGate(
        builder: (context) {
          final child = context.read<ChildrenCubit>().state.selectedChild!;
          return BlocProvider(
            // A new cubit when the child changes.
            key: ValueKey(child.id),
            create: (ctx) => ProgressReportCubit(
              childId: child.id,
              repository: ctx.read<ProgressReportRepository>(),
              initialSubject: subject,
            )..load(),
            child: _Body(child: child, save: save),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.child, required this.save});

  final Child child;
  final PdfSaver save;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProgressReportCubit, ProgressReportState>(
      builder: (context, state) => switch (state) {
        ProgressReportLoading() => const LoadingView(),
        ProgressReportError(:final message) => ErrorView(
          message: message,
          onRetry: () => context.read<ProgressReportCubit>().load(),
        ),
        ProgressReportReady() => Column(
          children: [
            Expanded(
              child: _Content(state: state, child: child),
            ),
            if (state.report != null) _DownloadBar(state: state, save: save),
          ],
        ),
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state, required this.child});

  final ProgressReportReady state;
  final Child child;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProgressReportCubit>();
    final report = state.report;
    return RefreshIndicator(
      onRefresh: () => cubit.load(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          _Hero(child: child),
          const SizedBox(height: AppSpacing.lg),
          if (state.subjects.isEmpty)
            const AppCard(
              child: AppEmptyState(
                icon: Icons.menu_book_rounded,
                title: 'No subjects yet',
                subtitle: 'This child has no subjects to report on.',
                compact: true,
              ),
            )
          else ...[
            AppDropdown<String>(
              sheetTitle: 'Select subject',
              hint: 'Select subject',
              leading: Icon(
                Icons.auto_stories_rounded,
                size: 18,
                color: context.brand.primary,
              ),
              value: state.subject?.id,
              options: [
                for (final s in state.subjects)
                  AppOption(
                    id: s.id,
                    label: s.name,
                    subtitle: s.groupName.isEmpty ? null : s.groupName,
                  ),
              ],
              onChanged: (id) => cubit.selectSubject(
                state.subjects.firstWhere((s) => s.id == id),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.subject == null)
              const AppCard(
                child: AppEmptyState(
                  icon: Icons.touch_app_rounded,
                  title: 'Choose a subject',
                  subtitle: 'Pick a subject to read its progress report.',
                  compact: true,
                ),
              )
            else if (report == null)
              AppCard(
                child: AppEmptyState(
                  icon: Icons.hourglass_empty_rounded,
                  title: 'Waiting for the first tutor notes',
                  subtitle:
                      'Nothing has been shared for ${state.subject!.name} '
                      'yet. Once your child has had a few lessons, tutor '
                      'feedback and a progress summary will appear here.',
                  compact: true,
                ),
              )
            else ...[
              _PeriodChips(state: state),
              const SizedBox(height: AppSpacing.md),
              _ReportCard(report: report),
            ],
          ],
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.child});

  final Child child;

  @override
  Widget build(BuildContext context) {
    final meta = child.classLabel;
    return AppGradientHero(
      padding: const EdgeInsets.all(AppSpacing.lg),
      radius: BorderRadius.circular(AppRadius.lg),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.summarize_rounded, color: Colors.white),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingSmall.copyWith(
                    color: Colors.white,
                  ),
                ),
                Text(
                  [
                    if (meta.isNotEmpty) meta,
                    'Subject progress report',
                  ].join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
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

/// Only the periods that have a saved report for the subject.
class _PeriodChips extends StatelessWidget {
  const _PeriodChips({required this.state});

  final ProgressReportReady state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProgressReportCubit>();
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final p in state.periods)
          AppChip(
            label: p.label,
            selected: p == state.activePeriod,
            onTap: () => cubit.selectPeriod(p),
          ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final ProgressReport report;

  @override
  Widget build(BuildContext context) {
    final title = report.title.isEmpty ? 'Progress report' : report.title;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleMedium),
          if (report.periodLabel.isNotEmpty)
            Text(
              report.periodLabel,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              AppChip(
                label: _count(
                  report.feedbackCount,
                  'feedback note',
                  'feedback notes',
                ),
                icon: Icons.forum_rounded,
                color: context.brand.primary,
                dense: true,
              ),
              AppChip(
                label: _count(
                  report.assignmentCount,
                  'assignment submitted',
                  'assignments submitted',
                ),
                icon: Icons.assignment_turned_in_rounded,
                color: AppColors.accentTeal,
                dense: true,
              ),
            ],
          ),
          if (report.whatWentWell.isNotEmpty)
            _Note(
              title: 'What went well',
              icon: Icons.thumb_up_alt_rounded,
              color: AppColors.success,
              soft: AppColors.successSoft,
              lines: [report.whatWentWell],
            ),
          if (report.nextFocus.isNotEmpty)
            _Note(
              title: 'Focus next',
              icon: Icons.center_focus_strong_rounded,
              color: AppColors.warning,
              soft: AppColors.warningSoft,
              lines: [report.nextFocus],
            ),
          if (report.parentSupport.isNotEmpty)
            _Note(
              title: 'How you can help at home',
              icon: Icons.home_rounded,
              color: AppColors.accentPurple,
              soft: AppColors.accentPurpleSoft,
              lines: report.parentSupport,
            ),
          if (report.priorities.isNotEmpty)
            _Note(
              title: 'Priorities ahead',
              icon: Icons.flag_rounded,
              color: AppColors.info,
              soft: AppColors.infoSoft,
              lines: report.priorities,
            ),
        ],
      ),
    );
  }

  static String _count(int n, String one, String many) =>
      '$n ${n == 1 ? one : many}';
}

/// One tinted block of the report. Several lines become a bullet list.
class _Note extends StatelessWidget {
  const _Note({
    required this.title,
    required this.icon,
    required this.color,
    required this.soft,
    required this.lines,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Color soft;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final bullets = lines.length > 1;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Color.alphaBlend(soft.withValues(alpha: 0.5), AppColors.surface),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(child: Text(title, style: AppTextStyles.titleSmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                bullets ? '•  $line' : line,
                style: AppTextStyles.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Sticky action ────────────────────────────────────────────────────

class _DownloadBar extends StatelessWidget {
  const _DownloadBar({required this.state, required this.save});

  final ProgressReportReady state;
  final PdfSaver save;

  Future<void> _download(BuildContext context) async {
    final cubit = context.read<ProgressReportCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final pdf = await cubit.download();
    final failure = pdf == null
        ? (cubit.state is ProgressReportReady
              ? (cubit.state as ProgressReportReady).failure
              : null)
        : await save(pdf.bytes, pdf.fileName)
        ? null
        : 'The report could not be saved.';
    if (failure == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: PrimaryButton(
        label: 'Download PDF',
        icon: Icons.download_rounded,
        isLoading: state.downloading,
        onPressed: state.canDownload ? () => _download(context) : null,
      ),
    );
  }
}
