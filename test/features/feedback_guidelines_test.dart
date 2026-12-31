import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/widgets/app_chip.dart';
import 'package:skoolzstar/core/widgets/app_expandable_tile.dart';
import 'package:skoolzstar/core/widgets/app_selectable_tile.dart';
import 'package:skoolzstar/core/widgets/primary_button.dart';
import 'package:skoolzstar/data/repositories/feedback_guidelines_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_subjects_repository.dart';
import 'package:skoolzstar/features/chat/widgets/feedback_guidelines.dart';
import 'package:skoolzstar/features/chat/widgets/new_feedback_sheet.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_cubit.dart';
import 'package:skoolzstar/features/session_detail/cubit/session_detail_state.dart';
import 'package:skoolzstar/features/session_detail/view/feedback_tab.dart';

import '../helpers/detail_harness.dart';
import '../helpers/repo_fakes.dart';
import '../helpers/test_fonts.dart';

const _titles = ['Effort', 'Understanding', 'Homework'];

Widget _host(
  FakeFeedbackGuidelines repo,
  Widget child, {
  double? width,
  bool scroll = true,
}) => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<FeedbackGuidelinesRepository>.value(value: repo),
    RepositoryProvider<FeedbackSubjectsRepository>.value(
      value: FakeFeedbackSubjects(),
    ),
  ],
  child: MaterialApp(
    home: Scaffold(
      body: scroll
          ? SingleChildScrollView(
              child: SizedBox(width: width, child: child),
            )
          : child,
    ),
  ),
);

void main() {
  setUpAll(loadTestFonts);

  group('guideline helpers', () {
    test('a covered guideline is found whatever its case', () {
      expect(guidelineCovered('effort: tried hard', 'Effort'), isTrue);
      expect(guidelineCovered('Effort', 'Effort'), isFalse); // no line yet
      expect(guidelineCovered('', 'Effort'), isFalse);
    });

    test('adds a line for the guideline on a new line', () {
      expect(addGuideline('', 'Effort'), 'Effort: ');
      expect(addGuideline('Good week.', 'Effort'), 'Good week.\nEffort: ');
      expect(
        addGuideline('Effort: ok\n', 'Homework'),
        'Effort: ok\nHomework: ',
      );
    });

    test('does not add one that is already there or does not fit', () {
      expect(addGuideline('Effort: ok', 'Effort'), isNull);
      expect(addGuideline('', 'Effort', maxLength: 5), isNull);
      expect(addGuideline('', 'Effort', maxLength: 8), 'Effort: ');
    });
  });

  group('FeedbackGuidelines widget', () {
    late TextEditingController controller;

    setUp(() => controller = TextEditingController());
    tearDown(() => controller.dispose());

    Future<void> pump(
      WidgetTester tester,
      FakeFeedbackGuidelines repo, {
      int? maxLength,
      double? width,
    }) async {
      await tester.pumpWidget(
        _host(
          repo,
          FeedbackGuidelines(controller: controller, maxLength: maxLength),
          width: width,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the guidelines as chips, in the school order', (
      tester,
    ) async {
      await pump(tester, FakeFeedbackGuidelines(_titles));
      final labels = tester
          .widgetList<AppChip>(find.byType(AppChip))
          .map((c) => c.label);
      expect(labels, _titles);
      expect(find.text('0/3'), findsOneWidget);
    });

    testWidgets('takes no room while loading or with no guidelines', (
      tester,
    ) async {
      await pump(tester, FakeFeedbackGuidelines());
      expect(find.byType(AppChip), findsNothing);
      expect(tester.getSize(find.byType(FeedbackGuidelines)).height, 0);
    });

    testWidgets('tapping a chip starts a line for it, once', (tester) async {
      await pump(tester, FakeFeedbackGuidelines(_titles));
      await tester.tap(find.text('Effort'));
      await tester.pump();
      expect(controller.text, 'Effort: ');
      expect(controller.selection.baseOffset, controller.text.length);
      expect(find.text('1/3'), findsOneWidget);
      expect(
        tester.widget<AppChip>(find.widgetWithText(AppChip, 'Effort')).selected,
        isTrue,
      );

      // Tapping it again changes nothing.
      await tester.tap(find.text('Effort'));
      await tester.pump();
      expect(controller.text, 'Effort: ');

      await tester.tap(find.text('Homework'));
      await tester.pump();
      expect(controller.text, 'Effort: \nHomework: ');
    });

    testWidgets('keeps what the teacher already wrote', (tester) async {
      controller.text = 'Great lesson.';
      await pump(tester, FakeFeedbackGuidelines(_titles));
      await tester.tap(find.text('Understanding'));
      await tester.pump();
      expect(controller.text, 'Great lesson.\nUnderstanding: ');
    });

    testWidgets('typing a line by hand also counts as covered', (tester) async {
      await pump(tester, FakeFeedbackGuidelines(_titles));
      controller.text = 'homework: all done';
      await tester.pump();
      expect(find.text('1/3'), findsOneWidget);
      controller.clear();
      await tester.pump();
      expect(find.text('0/3'), findsOneWidget);
    });

    testWidgets('never pushes the message past its limit', (tester) async {
      await pump(tester, FakeFeedbackGuidelines(_titles), maxLength: 12);
      await tester.tap(find.text('Understanding')); // 15 characters with ": "
      await tester.pump();
      expect(controller.text, isEmpty);
      await tester.tap(find.text('Effort'));
      await tester.pump();
      expect(controller.text, 'Effort: ');
    });

    testWidgets('collapses to one slim header and back', (tester) async {
      await pump(tester, FakeFeedbackGuidelines(_titles));
      final open = tester.getSize(find.byType(FeedbackGuidelines)).height;
      await tester.tap(find.text('Guidelines · tap to add'));
      await tester.pump();
      expect(find.byType(AppChip), findsNothing);
      expect(
        tester.getSize(find.byType(FeedbackGuidelines)).height,
        lessThan(open),
      );
      await tester.tap(find.text('Guidelines · tap to add'));
      await tester.pump();
      expect(find.byType(AppChip), findsNWidgets(3));
    });

    testWidgets('stays on one line however many guidelines there are', (
      tester,
    ) async {
      final many = [for (var i = 1; i <= 25; i++) 'Guideline number $i'];
      await pump(tester, FakeFeedbackGuidelines(many), width: 320);
      expect(tester.takeException(), isNull);
      const few = _titles;
      await pump(tester, FakeFeedbackGuidelines(few), width: 320);
      // Same height as with three: the row scrolls sideways.
      final h = tester.getSize(find.byType(FeedbackGuidelines)).height;
      await pump(tester, FakeFeedbackGuidelines(many), width: 320);
      expect(tester.getSize(find.byType(FeedbackGuidelines)).height, h);
    });

    testWidgets('a failed load says so quietly and can retry', (tester) async {
      final repo = FakeFeedbackGuidelines(_titles)
        ..error = const NetworkException();
      await pump(tester, repo);
      expect(find.text('Guidelines could not be loaded.'), findsOneWidget);
      repo.error = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(AppChip), findsNWidgets(3));
      expect(find.text('Guidelines could not be loaded.'), findsNothing);
    });

    testWidgets('fetches once per form', (tester) async {
      final repo = FakeFeedbackGuidelines(_titles);
      await pump(tester, repo);
      expect(repo.calls, 1);
    });
  });

  group('New feedback sheet', () {
    testWidgets('guidelines start the message and it still sends', (
      tester,
    ) async {
      NewFeedbackDraft? result;
      await tester.pumpWidget(
        _host(
          FakeFeedbackGuidelines(_titles),
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showNewFeedbackSheet(
                context,
                parentName: 'Muhammad',
                studentId: '7',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // Nothing to send yet.
      PrimaryButton send() => tester.widget<PrimaryButton>(
        find.widgetWithText(PrimaryButton, 'Send feedback'),
      );
      expect(send().onPressed, isNull);

      // A heading alone is not feedback.
      await tester.tap(find.text('Effort'));
      await tester.pump();
      expect(send().onPressed, isNull);
      expect(
        find.text('Write something after the headings to send.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byType(TextField),
        'Effort: worked hard all lesson',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(PrimaryButton, 'Send feedback'));
      await tester.pumpAndSettle();
      expect(result!.message, 'Effort: worked hard all lesson');
    });
  });

  group('Session feedback tab', () {
    testWidgets('guidelines are offered but need words to send', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(800, 3000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = await buildDetailCubit(RecordingHomeworkRepo(const []));
      addTearDown(cubit.close);
      await tester.pumpWidget(
        _host(
          FakeFeedbackGuidelines(_titles),
          scroll: false,
          BlocProvider.value(
            value: cubit,
            child: BlocBuilder<SessionDetailCubit, SessionDetailState>(
              builder: (_, s) => FeedbackTab(state: s as SessionDetailLoaded),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Guidelines · tap to add'), findsOneWidget);

      await tester.tap(find.byType(AppExpandableTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppSelectableTile).first);
      await tester.pump();
      PrimaryButton send() => tester.widget<PrimaryButton>(
        find.widgetWithText(PrimaryButton, 'Send to Parent'),
      );
      expect(send().onPressed, isNull);

      // A heading alone is not feedback; words after it are.
      await tester.tap(find.text('Understanding'));
      await tester.pump();
      expect(send().onPressed, isNull);
      await tester.enterText(
        find.byType(TextField).first,
        'Understanding: good',
      );
      await tester.pump();
      expect(send().onPressed, isNotNull);
    });
  });
}
