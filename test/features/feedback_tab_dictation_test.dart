import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/speech/dictation_scope.dart';
import 'package:skoolzstar/core/widgets/app_dropdown.dart';
import 'package:skoolzstar/core/widgets/app_expandable_tile.dart';
import 'package:skoolzstar/core/widgets/app_selectable_tile.dart';
import 'package:skoolzstar/core/widgets/dictation_button.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/data/models/feedback_model.dart';
import 'package:skoolzstar/data/models/homework_model.dart';
import 'package:skoolzstar/data/models/session_model.dart';
import 'package:skoolzstar/data/repositories/feedback_guidelines_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_subjects_repository.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_cubit.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_state.dart';
import 'package:skoolzstar/features/session_detail/view/feedback_tab.dart';

import '../core/speech/fake_dictation_engine.dart';
import '../helpers/detail_harness.dart';
import '../helpers/repo_fakes.dart';

/// Records what was submitted, then fails so the form keeps its content.
class _RecordingFeedback implements FeedbackRepository {
  final messages = <String>[];
  final reviews = <String>[];

  @override
  Future<List<FeedbackMessage>> getMessagesForSession(Session s) async => [];

  @override
  Future<List<AssignmentReview>> getReviews(
    Session session,
    List<Homework> homeworks,
  ) async => [];

  @override
  Future<FeedbackSendResult> sendMessage(
    Session session,
    FeedbackMessage draft,
  ) async {
    messages.add(draft.message);
    throw Exception('recorded');
  }

  @override
  Future<AssignmentReview> saveReview(AssignmentReview review) async {
    reviews.add(review.reviewText);
    throw Exception('recorded');
  }
}

/// Like a real recogniser: the final words arrive some time after stop().
class _SlowStopEngine extends FakeDictationEngine {
  @override
  Future<void> stop() async => stops++;
}

void main() {
  late _RecordingFeedback repo;

  Future<void> pump(WidgetTester tester, FakeDictationEngine? engine) async {
    tester.view
      ..physicalSize = const Size(800, 3000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repo = _RecordingFeedback();
    final cubit = await buildDetailCubit(
      RecordingHomeworkRepo([
        Homework(
          id: '1',
          sessionId: 's1',
          title: 'Essay',
          description: 'Write',
          classId: '23',
          subjectId: '18',
          deadline: DateTime(2030),
          maxMarks: 50,
        ),
      ]),
      feedback: repo,
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<FeedbackGuidelinesRepository>.value(
            value: FakeFeedbackGuidelines(),
          ),
          RepositoryProvider<FeedbackSubjectsRepository>.value(
            value: FakeFeedbackSubjects(),
          ),
        ],
        child: MaterialApp(
          home: DictationScope(
            engine: engine,
            child: Scaffold(
              body: BlocProvider.value(
                value: cubit,
                child: BlocBuilder<SessionDetailCubit, SessionDetailState>(
                  builder: (_, s) =>
                      FeedbackTab(state: s as SessionDetailLoaded),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Mic order on the tab: General Feedback, then Assignment Review.
  Future<void> tapMic(WidgetTester tester, int index) async {
    await tester.tap(find.byType(DictationButton).at(index));
    await tester.pump();
    await tester.pump();
  }

  Future<void> pickStudent(WidgetTester tester) async {
    await tester.tap(find.byType(AppDropdown<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_rounded).last);
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(PrimaryButton, label);
  bool enabled(WidgetTester t, String label) =>
      t.widget<PrimaryButton>(button(label)).onPressed != null;

  testWidgets('no mic without a dictation engine', (tester) async {
    await pump(tester, null);
    expect(find.byType(DictationButton), findsNothing);
  });

  testWidgets('dictated message enables sending; last words are sent once', (
    tester,
  ) async {
    final engine = _SlowStopEngine();
    await pump(tester, engine);
    await tester.tap(find.byType(AppExpandableTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppSelectableTile).first);
    await tester.pump();
    expect(enabled(tester, 'Send to Parent'), isFalse);

    await tapMic(tester, 0);
    engine.say('worked');
    await tester.pump();
    expect(enabled(tester, 'Send to Parent'), isTrue);

    await tester.tap(button('Send to Parent'));
    await tester.tap(button('Send to Parent'));
    await tester.pump();
    expect(repo.messages, isEmpty, reason: 'still waiting for the last words');

    engine
      ..say('worked very hard', isFinal: true)
      ..end();
    await tester.pump();
    await tester.pump();
    expect(repo.messages, ['worked very hard']);
  });

  testWidgets('dictated review enables saving; last words are saved', (
    tester,
  ) async {
    final engine = FakeDictationEngine()..finalOnStop = 'good effort';
    await pump(tester, engine);
    await pickStudent(tester);
    expect(enabled(tester, 'Save Review'), isFalse);

    await tapMic(tester, 1);
    engine.say('good');
    await tester.pump();
    expect(enabled(tester, 'Save Review'), isTrue);

    await tester.tap(button('Save Review'));
    await tester.pump();
    await tester.pump();
    expect(repo.reviews, ['good effort']);
  });

  testWidgets('only one field can listen at a time', (tester) async {
    final engine = FakeDictationEngine();
    await pump(tester, engine);
    await tapMic(tester, 0);
    expect(engine.starts, 1);

    await tester.tap(find.byType(DictationButton).at(1), warnIfMissed: false);
    await tester.pump();
    expect(engine.starts, 1);

    engine.end();
    await tester.pump();
    await tapMic(tester, 1);
    expect(engine.starts, 2);
  });

  testWidgets('leaving while listening stops the engine', (tester) async {
    final engine = FakeDictationEngine();
    await pump(tester, engine);
    await tapMic(tester, 0);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(tester.takeException(), isNull);
    expect(engine.cancels, 1);
  });
}
