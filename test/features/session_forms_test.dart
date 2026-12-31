import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/utils/attachment_picker.dart';
import 'package:skoolzstar/core/widgets/app_dropdown.dart';
import 'package:skoolzstar/core/widgets/app_expandable_tile.dart';
import 'package:skoolzstar/core/widgets/app_selectable_tile.dart';
import 'package:skoolzstar/core/widgets/app_upload_box.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/data/models/class_group.dart';
import 'package:skoolzstar/data/models/feedback_model.dart';
import 'package:skoolzstar/data/models/subject_model.dart';
import 'package:skoolzstar/data/repositories/attendance_repository.dart';
import 'package:skoolzstar/data/repositories/class_repository.dart';
import 'package:skoolzstar/data/repositories/homework_repository.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';
import 'package:skoolzstar/data/repositories/subject_repository.dart';
import 'package:skoolzstar/features/session_detail/view/session_detail_screen.dart';
import 'package:skoolzstar/data/models/homework_model.dart';
import 'package:skoolzstar/data/models/session_model.dart';
import 'package:skoolzstar/data/repositories/feedback_guidelines_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_subjects_repository.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_cubit.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_state.dart';
import 'package:skoolzstar/features/session_detail/view/feedback_tab.dart';
import 'package:skoolzstar/features/session_detail/view/homework_tab.dart';

import '../helpers/detail_harness.dart';
import '../helpers/repo_fakes.dart';
import 'parent/hand_in_fakes.dart';

/// Counts saves and holds each one until [gate] completes.
class _SlowFeedback implements FeedbackRepository {
  final gate = Completer<void>();
  int saves = 0;

  @override
  Future<List<FeedbackMessage>> getMessagesForSession(Session s) async => [];

  @override
  Future<List<AssignmentReview>> getReviews(
    Session session,
    List<Homework> homeworks,
  ) async => [];

  @override
  Future<FeedbackSendResult> sendMessage(Session s, FeedbackMessage draft) =>
      throw UnimplementedError();

  @override
  Future<AssignmentReview> saveReview(AssignmentReview review) async {
    saves++;
    await gate.future;
    return review;
  }
}

class _OneSession implements SessionRepository {
  _OneSession(this.session);
  final Session session;

  @override
  Future<List<Session>> getBetween(
    DateTime from,
    DateTime to, {
    bool refresh = false,
  }) async => [session];

  @override
  Future<Session?> getById(String id) async => session;
}

class _NoClasses implements ClassRepository {
  @override
  Future<List<ClassGroup>> getAll() async => const [];
}

class _NoSubjects implements SubjectRepository {
  @override
  Future<List<Subject>> getAll() async => const [];
}

Future<void> _pump(
  WidgetTester tester,
  Widget Function(SessionDetailLoaded) body, {
  FeedbackRepository? feedback,
  AttachmentPicker? picker,
}) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = await buildDetailCubit(
    RecordingHomeworkRepo([
      Homework(
        id: '1',
        sessionId: 's1',
        classId: '23',
        subjectId: '18',
        title: 'Algebra',
        description: '',
        deadline: DateTime(2030),
        maxMarks: 50,
      ),
    ]),
    feedback: feedback,
  );
  addTearDown(cubit.close);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<FeedbackSubjectsRepository>.value(
          value: FakeFeedbackSubjects(),
        ),
        RepositoryProvider<FeedbackGuidelinesRepository>.value(
          value: FakeFeedbackGuidelines(),
        ),
        RepositoryProvider<AttachmentPicker>.value(
          value: picker ?? FakePicker(),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: BlocBuilder<SessionDetailCubit, SessionDetailState>(
              builder: (_, s) => body(s as SessionDetailLoaded),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a double tap saves a review once', (tester) async {
    final repo = _SlowFeedback();
    await _pump(tester, (s) => FeedbackTab(state: s), feedback: repo);
    await tester.tap(find.byType(AppDropdown<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_rounded).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Good effort');
    await tester.pump();

    final save = find.byWidgetPredicate(
      (w) => w is PrimaryButton && w.label == 'Save Review',
    );
    await tester.tap(save);
    await tester.tap(save);
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    expect(repo.saves, 1);
    expect(tester.widget<PrimaryButton>(save).isLoading, isTrue);

    repo.gate.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<PrimaryButton>(save).isLoading, isFalse);
  });

  testWidgets('half-written forms survive switching tabs', (tester) async {
    final tabs = TabController(length: 4, vsync: tester);
    addTearDown(tabs.dispose);
    await _pump(
      tester,
      (s) => TabBarView(
        controller: tabs,
        children: [
          const SizedBox(),
          const SizedBox(),
          HomeworkTab(state: s),
          FeedbackTab(state: s, tabs: tabs),
        ],
      ),
    );
    tabs.animateTo(2);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Draft title');
    tabs.animateTo(3);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Draft review');
    tabs.animateTo(0);
    await tester.pumpAndSettle();
    tabs.animateTo(2);
    await tester.pumpAndSettle();
    expect(find.text('Draft title'), findsOneWidget);
    tabs.animateTo(3);
    await tester.pumpAndSettle();
    expect(find.text('Draft review'), findsOneWidget);
  });

  testWidgets('a field tapped while the tab slides in keeps the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<SessionRepository>.value(
            value: _OneSession(
              Session(
                id: 's1',
                date: DateTime(now.year, now.month, now.day),
                startTime: '09:00',
                endTime: '10:00',
                classIds: const ['23'],
                subjectIds: const ['18'],
                teacherId: '3',
                occurrenceId: 1,
                scheduleId: 1,
              ),
            ),
          ),
          RepositoryProvider<ClassRepository>.value(value: _NoClasses()),
          RepositoryProvider<SubjectRepository>.value(value: _NoSubjects()),
          RepositoryProvider<AttendanceRepository>.value(
            value: FakeAttendanceRepo(),
          ),
          RepositoryProvider<HomeworkRepository>.value(
            value: RecordingHomeworkRepo([]),
          ),
          RepositoryProvider<FeedbackRepository>.value(value: _SlowFeedback()),
        ],
        child: const MaterialApp(home: SessionDetailScreen(sessionId: 's1')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.assignment_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final title = find.descendant(
      of: find.byType(HomeworkTab),
      matching: find.byType(EditableText),
    );
    tester.state<EditableTextState>(title.first).requestKeyboard();
    await tester.pumpAndSettle();
    expect(
      tester.state<EditableTextState>(title.first).widget.focusNode.hasFocus,
      isTrue,
    );

    await tester.tap(find.byIcon(Icons.rule_rounded));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('only students the task was assigned to can be reviewed', (
    tester,
  ) async {
    await _pump(
      tester,
      (s) => FeedbackTab(
        state: s.copyWith(
          homeworks: [
            s.homeworks.first.copyWith(
              assignedStudentIds: [s.students.first.id],
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(AppDropdown<String>).at(1));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
  });

  testWidgets('homework maximum marks must be 1 to 100', (tester) async {
    await _pump(tester, (s) => HomeworkTab(state: s));
    const error = 'Enter a number from 1 to 100.';
    expect(find.text(error), findsNothing);
    for (final bad in ['', '0', '101']) {
      await tester.enterText(find.byType(TextField).at(2), bad);
      await tester.pump();
      expect(find.text(error), findsOneWidget, reason: '"$bad"');
    }
    await tester.enterText(find.byType(TextField).at(2), '20');
    await tester.pump();
    expect(find.text(error), findsNothing);
  });

  group('homework attachments', () {
    Future<void> choose(WidgetTester tester, String source) async {
      await tester.tap(find.text(source));
      await tester.pumpAndSettle();
    }

    testWidgets('come from the camera, photos or files', (tester) async {
      final picker = FakePicker()
        ..camera = file('shot.jpg')
        ..photos = [file('page.png')]
        ..files = [file('sheet.pdf')];
      await _pump(tester, (s) => HomeworkTab(state: s), picker: picker);
      await choose(tester, 'Take photo');
      expect(find.text('shot.jpg'), findsOneWidget);
      await choose(tester, 'Gallery');
      expect(find.text('page.png'), findsOneWidget);
      expect(picker.lastPhotoMax, 4);
      await choose(tester, 'Files');
      expect(find.text('sheet.pdf'), findsOneWidget);
      expect(find.byType(AppFileTile), findsNWidgets(3));
    });

    testWidgets('a cancelled camera adds nothing', (tester) async {
      await _pump(tester, (s) => HomeworkTab(state: s));
      await choose(tester, 'Take photo');
      expect(find.byType(AppFileTile), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a denied camera is explained and can be retried', (
      tester,
    ) async {
      const message = 'Allow camera access in Settings to take a photo.';
      final picker = FakePicker()
        ..error = const AttachmentPickException(message);
      await _pump(tester, (s) => HomeworkTab(state: s), picker: picker);
      await choose(tester, 'Take photo');
      expect(find.text(message), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('keeps what fits and explains the rest', (tester) async {
      final picker = FakePicker()
        ..files = [
          file('movie.mp4'),
          for (var i = 0; i < 5; i++) file('f$i.pdf'),
        ];
      await _pump(tester, (s) => HomeworkTab(state: s), picker: picker);
      await choose(tester, 'Files');
      expect(find.byType(AppFileTile), findsNWidgets(4));
      expect(
        find.textContaining('movie.mp4 is not a supported file type.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a long recipient list stays closed, then scrolls in its tile', (
    tester,
  ) async {
    await _pump(
      tester,
      (s) => FeedbackTab(
        state: s.copyWith(
          students: [
            for (var i = 0; i < 40; i++)
              s.students.first.copyWith(
                id: 'r$i',
                firstName: 'Pupil',
                lastName: '$i',
              ),
          ],
        ),
      ),
    );
    final tile = find.byType(AppExpandableTile);
    expect(find.text('Select students'), findsOneWidget);
    expect(find.byType(AppSelectableTile), findsNothing);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.getSize(tile).height, lessThan(400));
    await tester.tap(find.widgetWithText(AppSelectableTile, 'Pupil 0'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Pupil 39'),
      200,
      scrollable: find
          .descendant(of: tile, matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(find.text('Pupil 39'));
    await tester.pump();

    // Closed again, it still says who is picked.
    await tester.tap(find.text('Pupil 0, Pupil 39'));
    await tester.pumpAndSettle();
    expect(find.byType(AppSelectableTile), findsNothing);
    expect(find.text('Pupil 0, Pupil 39'), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('2')), findsOneWidget);
  });

  testWidgets('homework students open in a tile; select all works closed', (
    tester,
  ) async {
    await _pump(
      tester,
      (s) => HomeworkTab(
        state: s.copyWith(
          students: [
            for (var i = 0; i < 40; i++)
              s.students.first.copyWith(
                id: 'r$i',
                classGroupId: '23',
                firstName: 'Pupil',
                lastName: '$i',
              ),
          ],
        ),
      ),
    );
    final tile = find.byType(AppExpandableTile);
    expect(find.byType(AppSelectableTile), findsNothing);

    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(
      find.descendant(of: tile, matching: find.text('40')),
      findsOneWidget,
    );
    await tester.tap(find.text('Clear all'));
    await tester.pump();

    await tester.tap(find.text('Select students'));
    await tester.pumpAndSettle();
    expect(tester.getSize(tile).height, lessThan(400));
    await tester.tap(find.text('Pupil 1'));
    await tester.pump();
    await tester.tap(find.text('Pupil 1').first);
    await tester.pumpAndSettle();
    expect(find.byType(AppSelectableTile), findsNothing);
    expect(find.text('Pupil 1'), findsOneWidget);
  });
}
