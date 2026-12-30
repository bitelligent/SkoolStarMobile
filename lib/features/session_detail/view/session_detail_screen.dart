import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/theme/system_ui.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';
import 'package:skoolzstar/core/widgets/app_pill_tabs.dart';
import 'package:skoolzstar/core/widgets/app_top_bar.dart';
import 'package:skoolzstar/core/widgets/loading_view.dart';
import 'package:skoolzstar/data/repositories/attendance_repository.dart';
import 'package:skoolzstar/data/repositories/class_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_repository.dart';
import 'package:skoolzstar/data/repositories/homework_repository.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';
import 'package:skoolzstar/data/repositories/subject_repository.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_cubit.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_state.dart';
import 'package:skoolzstar/features/session_detail/view/attendance_tab.dart';
import 'package:skoolzstar/features/session_detail/view/feedback_tab.dart';
import 'package:skoolzstar/features/session_detail/view/homework_tab.dart';
import 'package:skoolzstar/features/session_detail/view/session_tab.dart';

class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({
    required this.sessionId,
    this.openFeedback = false,
    super.key,
  });

  final String sessionId;

  /// Starts on the Feedback tab (a tapped feedback reminder).
  final bool openFeedback;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SessionDetailCubit(
        sessionId: sessionId,
        sessionRepository: context.read<SessionRepository>(),
        classRepository: context.read<ClassRepository>(),
        subjectRepository: context.read<SubjectRepository>(),
        attendanceRepository: context.read<AttendanceRepository>(),
        homeworkRepository: context.read<HomeworkRepository>(),
        feedbackRepository: context.read<FeedbackRepository>(),
      )..load(),
      child: _SessionDetailView(initialTab: openFeedback ? _feedbackTab : 0),
    );
  }
}

/// Position of the Feedback tab.
const int _feedbackTab = 3;

class _SessionDetailView extends StatefulWidget {
  const _SessionDetailView({required this.initialTab});

  final int initialTab;

  @override
  State<_SessionDetailView> createState() => _SessionDetailViewState();
}

class _SessionDetailViewState extends State<_SessionDetailView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 4,
    initialIndex: widget.initialTab,
    vsync: this,
  )..addListener(_onTabChanged);
  late int _tabIndex = widget.initialTab;

  /// The controller also notifies when its slide ends; closing the keyboard
  /// then would take it from a field that was just tapped.
  void _onTabChanged() {
    if (_tabs.index == _tabIndex) return;
    _tabIndex = _tabs.index;
    context.dismissKeyboard();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionDetailCubit, SessionDetailState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          // Once loaded, the navy header carries the back button and title.
          appBar: state is SessionDetailLoaded
              ? null
              : const AppTopBar(title: 'Session'),
          body: switch (state) {
            SessionDetailInitial() ||
            SessionDetailLoading() => const LoadingView(),
            SessionDetailError(:final message) => ErrorView(
              message: message,
              onRetry: () => context.read<SessionDetailCubit>().load(),
            ),
            SessionDetailLoaded() => Column(
              children: [
                _SessionHeader(state: state, tabs: _tabs),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      SessionTab(
                        state: state,
                        onJumpToFeedback: () => _tabs.animateTo(_feedbackTab),
                        onJumpToAttendance: () => _tabs.animateTo(1),
                      ),
                      AttendanceTab(state: state),
                      HomeworkTab(state: state),
                      FeedbackTab(state: state, tabs: _tabs),
                    ],
                  ),
                ),
              ],
            ),
          },
        );
      },
    );
  }
}

/// Navy header: back button, the session's subjects and time, and the
/// section tabs, with rounded lower corners.
class _SessionHeader extends StatelessWidget {
  const _SessionHeader({required this.state, required this.tabs});

  final SessionDetailLoaded state;
  final TabController tabs;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final session = state.session;
    final subjects = state.subjects
        .where((s) => session.subjectIds.contains(s.id))
        .map((s) => s.name)
        .toSet() // the same subject can exist once per class
        .toList();
    final when = [
      DateFormat('EEEE d MMM').format(session.date),
      '${session.startTime} – ${session.endTime}',
    ].join(' · ');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.onDark,
      child: Container(
        decoration: BoxDecoration(
          color: brand.primary,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(AppRadius.xxl),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _BackButton(onTap: () => Navigator.of(context).maybePop()),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subjects.isEmpty ? 'Session' : subjects.join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headingLarge.copyWith(
                              color: brand.onPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            when,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: brand.onPrimaryMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPillTabs(
                  controller: tabs,
                  variant: AppPillTabsVariant.dark,
                  height: 44,
                  items: const [
                    AppPillTab(label: 'Session', icon: Icons.podcasts_rounded),
                    AppPillTab(label: 'Attendance', icon: Icons.rule_rounded),
                    AppPillTab(
                      label: 'Homework',
                      icon: Icons.assignment_rounded,
                    ),
                    AppPillTab(label: 'Feedback', icon: Icons.reviews_rounded),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round outlined back button for dark headers.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Semantics(
      button: true,
      label: 'Back',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: brand.primaryRaised, width: 1.5),
          ),
          child: Icon(Icons.chevron_left_rounded, color: brand.onPrimary),
        ),
      ),
    );
  }
}
