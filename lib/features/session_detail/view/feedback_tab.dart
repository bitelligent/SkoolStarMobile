import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolzstar/core/speech/dictation_controller.dart';
import 'package:skoolzstar/core/speech/dictation_scope.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/app_dropdown.dart';
import 'package:skoolzstar/core/widgets/app_empty_state.dart';
import 'package:skoolzstar/core/widgets/app_expandable_tile.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/app_selectable_tile.dart';
import 'package:skoolzstar/core/widgets/app_sheet.dart';
import 'package:skoolzstar/core/widgets/dictation_button.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/data/models/feedback_model.dart';
import 'package:skoolzstar/data/models/student_model.dart';
import 'package:skoolzstar/features/chat/widgets/feedback_guidelines.dart';
import 'package:skoolzstar/features/chat/widgets/feedback_subject_picker.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_cubit.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_state.dart';

/// Fourth tab — two cards: "General Feedback" (parent message with
/// positive-tone toggle) and "Assignment Review and Marks" (grade a
/// student for a specific homework).
class FeedbackTab extends StatefulWidget {
  const FeedbackTab({required this.state, this.tabs, super.key});

  final SessionDetailLoaded state;

  /// The screen's tabs: leaving this one stops voice input.
  final TabController? tabs;

  @override
  State<FeedbackTab> createState() => _FeedbackTabState();
}

class _FeedbackTabState extends State<FeedbackTab>
    with AutomaticKeepAliveClientMixin {
  /// A half-written form survives a look at another tab.
  @override
  bool get wantKeepAlive => true;

  final _message = TextEditingController();
  final _review = TextEditingController();
  final _marks = TextEditingController(text: '0');

  final Set<String> _recipientIds = {};
  bool _recipientsOpen = false;
  bool _isPositive = true;
  String? _subject;
  String? _taskId;
  String? _studentId;

  DictationController? _messageDictation;
  DictationController? _reviewDictation;

  /// Waiting for the last spoken words; ignores a second tap meanwhile.
  bool _settling = false;

  /// A request is on its way: a second tap must not send it twice.
  bool _sending = false;
  bool _savingReview = false;

  @override
  void initState() {
    super.initState();
    _taskId = widget.state.homeworks.firstOrNull?.id;
    // Guideline chips and dictation change the text without typing.
    _message.addListener(_refresh);
    _review.addListener(_refresh);
    _tabIndex = widget.tabs?.index;
    widget.tabs?.addListener(_onTabChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final engine = DictationScope.maybeOf(context);
    if (_messageDictation == null && engine != null) {
      _messageDictation = DictationController(engine: engine, text: _message)
        ..addListener(_refresh);
      _reviewDictation = DictationController(engine: engine, text: _review)
        ..addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  int? _tabIndex;

  void _onTabChanged() {
    // Also called when the slide ends: only a real change counts.
    if (widget.tabs?.index == _tabIndex) return;
    _tabIndex = widget.tabs?.index;
    for (final dictation in [_messageDictation, _reviewDictation]) {
      if (dictation?.isBusy ?? false) unawaited(dictation!.stopAndSettle());
    }
  }

  @override
  void didUpdateWidget(covariant FeedbackTab old) {
    super.didUpdateWidget(old);
    // The selected task may have been deleted from the Homework tab.
    final ids = widget.state.homeworks.map((h) => h.id);
    if (_taskId != null && !ids.contains(_taskId)) {
      _taskId = widget.state.homeworks.firstOrNull?.id;
      if (!_reviewStudents.any((s) => s.id == _studentId)) _studentId = null;
    }
  }

  @override
  void dispose() {
    widget.tabs?.removeListener(_onTabChanged);
    for (final dictation in [_messageDictation, _reviewDictation]) {
      dictation
        ?..removeListener(_refresh)
        ..dispose();
    }
    _message.removeListener(_refresh);
    _review.removeListener(_refresh);
    _message.dispose();
    _review.dispose();
    _marks.dispose();
    super.dispose();
  }

  /// Mic for one field. Both fields share one recogniser, so the mic is
  /// disabled while the [other] field is using it.
  Widget? _mic(DictationController? own, DictationController? other) {
    if (own == null) return null;
    final blocked = other?.isBusy ?? false;
    return IgnorePointer(
      ignoring: blocked,
      child: Opacity(
        opacity: blocked ? 0.4 : 1,
        child: DictationButton(controller: own),
      ),
    );
  }

  /// Submitting while still listening: take what was heard so far. Returns
  /// `false` when the submit should not go ahead.
  Future<bool> _settle(DictationController? dictation) async {
    if (_settling) return false;
    if (dictation == null || !dictation.isBusy) return true;
    _settling = true;
    await dictation.stopAndSettle();
    _settling = false;
    return mounted;
  }

  Future<void> _send() async {
    if (_sending) return;
    context.dismissKeyboard();
    if (!await _settle(_messageDictation) || !mounted) return;
    final draft = FeedbackMessage(
      id: '',
      sessionId: widget.state.session.id,
      studentIds: _recipientIds.toList(),
      message: _message.text.trim(),
      isPositive: _isPositive,
      subject: _subject,
    );
    final cubit = context.read<SessionDetailCubit>();
    setState(() => _sending = true);
    final ok = await cubit.sendFeedback(draft);
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Feedback sent to parent' : cubit.lastActionError),
      ),
    );
    if (!ok && cubit.lastFailedStudentIds.isNotEmpty) {
      // Keep only the students that did not receive it, so a retry cannot
      // send duplicates to the ones that did.
      setState(() {
        _recipientIds
          ..clear()
          ..addAll(cubit.lastFailedStudentIds);
      });
    }
    if (ok) {
      setState(() {
        _message.clear();
        _recipientIds.clear();
        _subject = null;
      });
    }
  }

  /// Who the selected task was assigned to (everyone when not known).
  List<Student> get _reviewStudents {
    final all = widget.state.students;
    final assigned = widget.state.homeworks
        .where((h) => h.id == _taskId)
        .firstOrNull
        ?.assignedStudentIds;
    if (assigned == null || assigned.isEmpty) return all;
    final list = all.where((s) => assigned.contains(s.id)).toList();
    return list.isEmpty ? all : list;
  }

  void _pickTask(String? id) => setState(() {
    _taskId = id;
    if (!_reviewStudents.any((s) => s.id == _studentId)) _studentId = null;
  });

  /// Highest mark the selected task allows.
  int get _maxMarks =>
      widget.state.homeworks
          .where((h) => h.id == _taskId)
          .firstOrNull
          ?.maxMarks ??
      100;

  int? get _marksValue => int.tryParse(_marks.text.trim());

  String? get _marksError {
    final v = _marksValue;
    if (v == null) return 'Enter the marks.';
    if (v > _maxMarks) return 'Cannot exceed the task\'s $_maxMarks marks.';
    return null;
  }

  /// Who is picked, so the closed tile still tells.
  String get _recipientsTitle {
    final students = widget.state.students;
    if (students.isEmpty) return 'No students in this session';
    if (_recipientIds.isEmpty) return 'Select students';
    return [
      for (final s in students)
        if (_recipientIds.contains(s.id)) '${s.firstName} ${s.lastName}'.trim(),
    ].join(', ');
  }

  /// What the message still needs before it can be sent.
  String? get _sendProblem => _recipientIds.isEmpty
      ? 'Pick at least one student.'
      : feedbackProblem(_message.text);

  /// What the review still needs; bad marks are flagged at their own field.
  String? get _reviewProblem {
    if (_taskId == null) return 'Pick a task to review.';
    if (_studentId == null) return 'Pick a student.';
    if (_marksError == null && _review.text.trim().isEmpty) {
      return 'Write a review to save.';
    }
    return null;
  }

  bool get _canSaveReview => _reviewProblem == null && _marksError == null;

  Future<void> _saveReview() async {
    if (_savingReview) return;
    context.dismissKeyboard();
    if (!await _settle(_reviewDictation) || !mounted) return;
    final marks = _marksValue ?? 0;
    final draft = AssignmentReview(
      id: '',
      sessionId: widget.state.session.id,
      homeworkId: _taskId ?? '',
      studentId: _studentId ?? '',
      marks: marks,
      reviewText: _review.text.trim(),
    );
    final cubit = context.read<SessionDetailCubit>();
    setState(() => _savingReview = true);
    final ok = await cubit.saveReview(draft);
    if (!mounted) return;
    setState(() => _savingReview = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Review saved' : cubit.lastActionError)),
    );
    if (ok) {
      setState(() {
        _review.clear();
        _marks.text = '0';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = widget.state;
    final homeworks = state.homeworks;
    final students = state.students;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        // ---------- General Feedback ----------
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSectionTitle(
                title: 'General Feedback',
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormField(
                label: 'Recipients',
                required: true,
                hint: 'Feedback is sent to each selected student\'s parent.',
                child: AppExpandableTile(
                  title: _recipientsTitle,
                  count: _recipientIds.length,
                  expanded: _recipientsOpen,
                  onToggle: () {
                    context.dismissKeyboard();
                    setState(() => _recipientsOpen = !_recipientsOpen);
                  },
                  children: [
                    for (final s in students)
                      AppSelectableTile(
                        title: '${s.firstName} ${s.lastName}',
                        subtitle: s.rollNo.isEmpty ? null : 'Roll ${s.rollNo}',
                        avatarName: '${s.firstName} ${s.lastName}',
                        selected: _recipientIds.contains(s.id),
                        onToggle: () => setState(() {
                          if (!_recipientIds.remove(s.id)) {
                            _recipientIds.add(s.id);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FeedbackSubjectPicker(
                studentIds: _recipientIds.toList(),
                value: _subject,
                noneLabel: "This lesson's subject",
                onChanged: (v) => setState(() => _subject = v),
              ),
              const SizedBox(height: AppSpacing.md),
              FeedbackGuidelines(controller: _message),
              const SizedBox(height: AppSpacing.sm),
              AppFormField(
                label: 'Message',
                required: true,
                child: AppTextField(
                  controller: _message,
                  hint: 'Write your message to the parent...',
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                  suffix: _mic(_messageDictation, _reviewDictation),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _isPositive
                      ? AppColors.successSoft
                      : AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isPositive
                          ? Icons.thumb_up_rounded
                          : Icons.priority_high_rounded,
                      color: _isPositive
                          ? AppColors.success
                          : AppColors.warning,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isPositive
                                ? 'Positive feedback'
                                : 'Needs attention',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: _isPositive
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                          Text(
                            _isPositive
                                ? 'Highlighted as a praise.'
                                : 'Highlighted as an area to improve.',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isPositive,
                      onChanged: (v) => setState(() => _isPositive = v),
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.success,
                      inactiveTrackColor: AppColors.warningSoft,
                      inactiveThumbColor: AppColors.warning,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Send to Parent',
                icon: Icons.send_rounded,
                isLoading: _sending,
                onPressed: _sendProblem == null ? _send : null,
              ),
              AppFormHint(_sendProblem),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // ---------- Assignment Review and Marks ----------
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSectionTitle(
                title: 'Assignment Review',
              ),
              const SizedBox(height: AppSpacing.md),
              if (homeworks.isEmpty)
                const AppEmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'No homework yet',
                  subtitle:
                      'Create a homework in the Homework tab first, then grade it here.',
                  compact: true,
                )
              else ...[
                AppFormField(
                  label: 'Task',
                  required: true,
                  child: AppDropdown<String>(
                    sheetTitle: 'Pick a task',
                    value: _taskId,
                    options: homeworks
                        .map(
                          (h) => AppOption<String>(
                            id: h.id,
                            label: h.title,
                            icon: Icons.assignment_rounded,
                            color: AppColors.accentPurple,
                            subtitle: 'Max ${h.maxMarks} marks',
                          ),
                        )
                        .toList(),
                    onChanged: _pickTask,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppFormField(
                  label: 'Student',
                  required: true,
                  child: AppDropdown<String>(
                    sheetTitle: 'Pick a student',
                    value: _studentId,
                    options: _reviewStudents
                        .map(
                          (s) => AppOption<String>(
                            id: s.id,
                            label: '${s.firstName} ${s.lastName}',
                            icon: Icons.person_rounded,
                            color: context.brand.primary,
                            subtitle: s.rollNo.isEmpty
                                ? null
                                : 'Roll ${s.rollNo}',
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _studentId = v),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppFormField(
                  label: 'Marks (0-$_maxMarks)',
                  required: true,
                  error: _marksError,
                  child: AppTextField(
                    controller: _marks,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppFormField(
                  label: 'Review for Parent and Student',
                  required: true,
                  child: AppTextField(
                    controller: _review,
                    hint: 'Write your review...',
                    maxLines: 4,
                    onChanged: (_) => setState(() {}),
                    suffix: _mic(_reviewDictation, _messageDictation),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Save Review',
                  icon: Icons.save_rounded,
                  isLoading: _savingReview,
                  onPressed: _canSaveReview ? _saveReview : null,
                ),
                AppFormHint(_reviewProblem),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
