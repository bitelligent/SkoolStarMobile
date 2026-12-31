import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/network/error_message.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/app_chip.dart';
import 'package:skoolzstar/core/utils/attachment_picker.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';
import 'package:skoolzstar/core/widgets/app_dropdown.dart';
import 'package:skoolzstar/core/widgets/app_empty_state.dart';
import 'package:skoolzstar/core/widgets/app_expandable_tile.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/app_selectable_tile.dart';
import 'package:skoolzstar/core/widgets/app_sheet.dart';
import 'package:skoolzstar/core/widgets/app_upload_box.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/data/models/homework_model.dart';
import 'package:skoolzstar/data/models/parent/assignment_submission.dart';
import 'package:skoolzstar/data/models/student_model.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_cubit.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_state.dart';
import 'package:skoolzstar/features/session_detail/widgets/homework_actions.dart';
import 'package:skoolzstar/features/session_detail/widgets/homework_detail_sheet.dart';

/// Third tab — Create Homework form plus a list of previously assigned
/// homework. Uses the shared [AppFormField], [AppTextField], [AppDropdown]
/// and [AppUploadSources] widgets so there's no inline boilerplate.
class HomeworkTab extends StatefulWidget {
  const HomeworkTab({required this.state, super.key});

  final SessionDetailLoaded state;

  @override
  State<HomeworkTab> createState() => _HomeworkTabState();
}

class _HomeworkTabState extends State<HomeworkTab>
    with AutomaticKeepAliveClientMixin {
  /// A half-written form survives a look at another tab.
  @override
  bool get wantKeepAlive => true;

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _maxMarks = TextEditingController(text: '100');

  String? _classId;
  String? _subjectId;
  DateTime? _deadlineDate;
  TimeOfDay? _deadlineTime;
  final Set<String> _selectedStudents = {};
  bool _studentsOpen = false;
  final List<HomeworkAttachment> _attachments = [];
  bool _uploading = false;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    // Prefer a class that has students: an empty one cannot be assigned to.
    final classIds = widget.state.session.classIds;
    _classId =
        classIds
            .where(
              (id) => widget.state.students.any((s) => s.classGroupId == id),
            )
            .firstOrNull ??
        classIds.firstOrNull;
    _subjectId = widget.state.session.subjectIds.firstOrNull;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _maxMarks.dispose();
    super.dispose();
  }

  Color _parseHex(String hex) {
    final value = hex.replaceFirst('#', '');
    return Color(int.parse('FF$value', radix: 16));
  }

  List<Student> get _studentsForClass => widget.state.students
      .where((s) => _classId == null || s.classGroupId == _classId)
      .toList();

  /// Who is picked, so the closed tile still tells.
  String get _studentsTitle => _selectedStudents.isEmpty
      ? 'Select students'
      : [
          for (final s in _studentsForClass)
            if (_selectedStudents.contains(s.id))
              '${s.firstName} ${s.lastName}'.trim(),
        ].join(', ');

  /// What the form still needs; marks and deadline are flagged at their own
  /// fields.
  String? get _missing {
    if (_classId == null) return 'Pick a class.';
    if (_subjectId == null) return 'Pick a subject.';
    if (_title.text.trim().isEmpty) return 'Enter a title.';
    if (_selectedStudents.isEmpty) return 'Pick at least one student.';
    return null;
  }

  bool get _canSubmit =>
      _missing == null && _maxMarksError == null && !_deadlinePassed;

  String? get _maxMarksError {
    final v = int.tryParse(_maxMarks.text.trim());
    return v == null || v < 1 || v > 100
        ? 'Enter a number from 1 to 100.'
        : null;
  }

  /// Picked date + time (end of day when no time is chosen; tomorrow when
  /// nothing is chosen).
  DateTime get _deadline => _deadlineDate == null
      ? DateTime.now().add(const Duration(days: 1))
      : DateTime(
          _deadlineDate!.year,
          _deadlineDate!.month,
          _deadlineDate!.day,
          _deadlineTime?.hour ?? 23,
          _deadlineTime?.minute ?? 59,
        );

  /// Only possible for today with an earlier time: past days cannot be
  /// picked.
  bool get _deadlinePassed => !_deadline.isAfter(DateTime.now());

  Future<void> _assign() async {
    if (_creating || _uploading) return;
    if (_deadlinePassed) {
      // The clock moved past the picked time while the form was open.
      setState(() {});
      return;
    }
    context.dismissKeyboard();
    final deadline = _deadline;
    final maxMarks = int.tryParse(_maxMarks.text) ?? 100;
    final draft = Homework(
      id: '',
      sessionId: widget.state.session.id,
      classId: _classId!,
      subjectId: _subjectId!,
      title: _title.text.trim(),
      description: _description.text.trim(),
      deadline: deadline,
      maxMarks: maxMarks.clamp(0, 100),
      assignedStudentIds: _selectedStudents.toList(),
      attachments: _attachments,
    );
    final cubit = context.read<SessionDetailCubit>();
    setState(() => _creating = true);
    final ok = await cubit.createHomework(draft);
    if (!mounted) return;
    setState(() => _creating = false);
    _toast(ok ? 'Homework assigned' : cubit.lastActionError);
    if (ok) {
      setState(() {
        _title.clear();
        _description.clear();
        _maxMarks.text = '100';
        _deadlineDate = null;
        _deadlineTime = null;
        _selectedStudents.clear();
        _attachments.clear();
      });
    }
  }

  static const _maxFiles = SubmissionRules.maxFiles;

  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  int get _room => _maxFiles - _attachments.length;

  Future<void> _takePhoto() =>
      _attach((picker) async => [?await picker.takePhoto()]);

  Future<void> _pickPhotos() => _attach((p) => p.pickPhotos(max: _room));

  Future<void> _pickFiles() => _attach((p) => p.pickFiles());

  Future<void> _attach(
    Future<List<PickedAttachment>> Function(AttachmentPicker) choose,
  ) async {
    if (_uploading || _creating || _room <= 0) return;
    context.dismissKeyboard();
    final picker = context.read<AttachmentPicker>();
    final cubit = context.read<SessionDetailCubit>();
    final room = _room;

    // Busy from here on: a phone can take a while to hand over photos.
    setState(() => _uploading = true);
    final problems = <String>[];
    try {
      final picked = await choose(picker);
      for (final file in picked.take(room)) {
        final problem = SubmissionRules.fileError(file.name, file.size);
        if (problem != null) {
          problems.add(problem);
          continue;
        }
        final uploaded = await cubit.uploadAttachment(
          fileName: file.name,
          bytes: await file.read(),
        );
        if (!mounted) return;
        if (uploaded == null) {
          problems.add('${file.name}: ${cubit.lastActionError}');
        } else {
          setState(() => _attachments.add(uploaded));
        }
      }
      if (picked.length > room) {
        problems.add('Only $_maxFiles files can be attached.');
      }
    } on AttachmentPickException catch (e) {
      problems.add(e.message);
    } on Object catch (e, st) {
      problems.add(errorMessage(e, st));
    }
    if (!mounted) return;
    setState(() => _uploading = false);
    if (problems.isNotEmpty) _toast(problems.take(3).join('\n'));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = widget.state;

    final classOptions = state.classes
        .where((c) => state.session.classIds.contains(c.id))
        .map(
          (c) => AppOption<String>(
            id: c.id,
            label: c.name,
            icon: Icons.groups_rounded,
            color: _parseHex(c.colorHex),
          ),
        )
        .toList();

    final subjectOptions = state.subjects
        .where((s) => state.session.subjectIds.contains(s.id))
        .map(
          (s) => AppOption<String>(
            id: s.id,
            label: s.name,
            icon: Icons.menu_book_rounded,
            color: _parseHex(s.colorHex),
          ),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSectionTitle(
                title: 'Create Homework',
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppFormField(
                      label: 'Class',
                      required: true,
                      child: AppDropdown<String>(
                        sheetTitle: 'Pick a class',
                        value: _classId,
                        options: classOptions,
                        onChanged: (v) => setState(() {
                          _classId = v;
                          _selectedStudents.clear();
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppFormField(
                      label: 'Subject',
                      required: true,
                      child: AppDropdown<String>(
                        sheetTitle: 'Pick a subject',
                        value: _subjectId,
                        options: subjectOptions,
                        onChanged: (v) => setState(() => _subjectId = v),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormField(
                label: 'Title',
                required: true,
                child: AppTextField(
                  controller: _title,
                  hint: 'eg. Chapter 3 — practice problems',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormField(
                label: 'Description',
                child: AppTextField(
                  controller: _description,
                  hint: 'Instructions for students...',
                  maxLines: 4,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppFormField(
                      label: 'Deadline',
                      child: AppDateField(
                        value: _deadlineDate,
                        // Past days cannot be a deadline.
                        firstDate: DateUtils.dateOnly(DateTime.now()),
                        onChanged: (d) => setState(() => _deadlineDate = d),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppFormField(
                      label: 'Time',
                      error: _deadlinePassed
                          ? 'Pick a time later than now.'
                          : null,
                      child: AppTimeField(
                        value: _deadlineTime,
                        onChanged: (t) => setState(() => _deadlineTime = t),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormField(
                label: 'Maximum marks',
                hint: 'Total score for this assignment (1-100).',
                error: _maxMarksError,
                required: true,
                child: AppTextField(
                  controller: _maxMarks,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormField(
                label: 'Attachments',
                hint:
                    'PDF, DOC, XLS, PPT, TXT, JPG, PNG, ZIP · max 15MB · up to 5 files',
                child: Column(
                  children: [
                    AppUploadSources(
                      enabled: !_uploading && !_creating && _room > 0,
                      onCamera: _takePhoto,
                      onGallery: _pickPhotos,
                      onFiles: _pickFiles,
                    ),
                    if (_uploading)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.md),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    ..._attachments.map(
                      (a) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: AppFileTile(
                          fileName: a.fileName,
                          sizeKb: a.sizeKb,
                          onRemove: () =>
                              setState(() => _attachments.remove(a)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppFormField(
                label: 'Students',
                required: true,
                hint: 'Homework is assigned only to selected students.',
                trailing: TextButton.icon(
                  onPressed: _studentsForClass.isEmpty
                      ? null
                      : () => setState(() {
                          if (_selectedStudents.length ==
                              _studentsForClass.length) {
                            _selectedStudents.clear();
                          } else {
                            _selectedStudents
                              ..clear()
                              ..addAll(_studentsForClass.map((s) => s.id));
                          }
                        }),
                  style: TextButton.styleFrom(
                    foregroundColor: context.brand.primary,
                  ),
                  icon: const Icon(Icons.select_all_rounded, size: 14),
                  label: Text(
                    _selectedStudents.length == _studentsForClass.length &&
                            _studentsForClass.isNotEmpty
                        ? 'Clear all'
                        : 'Select all',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: _studentsForClass.isEmpty
                          ? AppColors.textTertiary
                          : context.brand.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                child: _studentsForClass.isEmpty
                    ? AppEmptyState(
                        icon: Icons.person_off_outlined,
                        title: _classId == null
                            ? 'Pick a class first'
                            : 'No students in this class',
                        compact: true,
                      )
                    : AppExpandableTile(
                        title: _studentsTitle,
                        count: _selectedStudents.length,
                        expanded: _studentsOpen,
                        onToggle: () {
                          context.dismissKeyboard();
                          setState(() => _studentsOpen = !_studentsOpen);
                        },
                        children: [
                          for (final s in _studentsForClass)
                            AppSelectableTile(
                              title: '${s.firstName} ${s.lastName}',
                              subtitle: s.rollNo.isEmpty
                                  ? null
                                  : 'Roll ${s.rollNo}',
                              avatarName: '${s.firstName} ${s.lastName}',
                              selected: _selectedStudents.contains(s.id),
                              onToggle: () => setState(() {
                                if (!_selectedStudents.remove(s.id)) {
                                  _selectedStudents.add(s.id);
                                }
                              }),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Assign Task',
                icon: Icons.rocket_launch_rounded,
                isLoading: _creating,
                onPressed: _canSubmit && !_uploading ? _assign : null,
              ),
              AppFormHint(
                _uploading ? 'Wait for your files to upload.' : _missing,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSectionTitle(
                title: 'Assigned homework',
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${state.homeworks.length}',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (state.homeworks.isEmpty)
                const AppEmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'No homework yet',
                  subtitle: 'Tasks you assign will appear here.',
                  compact: true,
                )
              else
                ...state.homeworks.map(
                  (hw) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: HomeworkTile(
                      homework: hw,
                      onTap: () => showHomeworkDetail(
                        context,
                        homework: hw,
                        state: state,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class HomeworkTile extends StatelessWidget {
  const HomeworkTile({required this.homework, required this.onTap});

  final Homework homework;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(homework.title, style: AppTextStyles.titleSmall),
                ),
                AppChip(
                  label: homework.maxMarks == 1
                      ? '1 mark'
                      : '${homework.maxMarks} marks',
                  color: AppColors.accentPurple,
                  dense: true,
                ),
              ],
            ),
            if (homework.description.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                homework.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Wraps to a second line on narrow screens / large text
                // instead of overflowing.
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _Meta(
                        icon: Icons.calendar_today_rounded,
                        text:
                            'Due ${DateFormat('MMM d, h:mm a').format(homework.deadline)}',
                      ),
                      _Meta(
                        icon: Icons.people_outline_rounded,
                        text: homework.studentTotal == 1
                            ? '1 student'
                            : '${homework.studentTotal} students',
                      ),
                      if (homework.attachments.isNotEmpty)
                        _Meta(
                          icon: Icons.attach_file_rounded,
                          text: '${homework.attachments.length}',
                        ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.iconSubtle,
                ),
              ],
            ),
            HomeworkCardActions(homework: homework),
          ],
        ),
      ),
    );
  }
}

/// Small icon + label used in the homework card's meta line.
class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.iconSubtle),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
