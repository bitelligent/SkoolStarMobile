import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/router/app_router.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/core/speech/dictation_scope.dart';
import 'package:skoolzstar/core/widgets/dictation_button.dart';
import 'package:skoolzstar/data/models/auth/auth_context.dart';
import 'package:skoolzstar/data/models/auth/auth_session.dart';
import 'package:skoolzstar/data/models/missing_feedback.dart';
import 'package:skoolzstar/data/repositories/class_repository.dart';
import 'package:skoolzstar/data/repositories/feedback_guidelines_repository.dart';
import 'package:skoolzstar/data/repositories/institute_repository.dart';
import 'package:skoolzstar/data/repositories/missing_feedback_repository.dart';
import 'package:skoolzstar/data/repositories/notifications_repository.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';
import 'package:skoolzstar/data/repositories/subject_repository.dart';
import 'package:skoolzstar/data/repositories/user_repository.dart';
import 'package:skoolzstar/features/dashboard/view/dashboard_screen.dart';
import 'package:skoolzstar/features/missing_feedback/cubit/missing_feedback_cubit.dart';
import 'package:skoolzstar/features/missing_feedback/view/missing_feedback_screen.dart';

import '../core/speech/fake_dictation_engine.dart';
import '../helpers/fakes.dart';
import '../helpers/repo_fakes.dart';

const _json = {
  'items': [
    {
      'occurrenceId': 1201,
      'teacherId': 42,
      'studentId': 19,
      'studentName': 'Ayesha Khan',
      'studentPhotoUrl': '/uploads/students/a b.jpg',
      'sessionDate': '2026-12-28',
      'startTime': '09:00',
      'endTime': '10:00',
      'sessionLabel': 'Grade 5 · Maths',
      'daysPassed': 1,
      'hoursPassed': 4,
    },
    {'studentName': 'No ids'},
  ],
  'pageNumber': 1,
  'totalPages': 2,
  'totalCount': 26,
  'hasNextPage': true,
};

void main() {
  group('repository', () {
    late List<http.Request> requests;

    MissingFeedbackRepositoryImpl build(Object? body) {
      requests = [];
      return MissingFeedbackRepositoryImpl(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          httpClient: MockClient((r) async {
            requests.add(r);
            return jsonResponse(body);
          }),
        ),
        authRepository: FakeAuthRepository(),
      );
    }

    final range = missingFeedbackDefaultRange(DateTime(2026, 12, 30, 15));

    test('reads a page of the last 7 days', () async {
      final page = await build(_json).getPage(range: range, search: ' ay ');

      final url = requests.single.url;
      expect(url.path, '/api/TeacherSessionLogs/missing-feedback');
      expect(url.queryParameters, {
        'instituteId': '${FakeAuthRepository().currentContext!.instituteId}',
        'from': '2026-12-24',
        'to': '2026-12-30',
        'search': 'ay',
        'page': '1',
        'pageSize': '25',
      });
      expect(page.totalCount, 26);
      expect(page.hasNextPage, isTrue);
      final row = page.items.single; // the row without ids is dropped
      expect(row.studentName, 'Ayesha Khan');
      expect(row.passedLabel, '1 day 4 hours ago');
      expect(
        row.studentPhotoUrl,
        'https://api.test/uploads/students/a%20b.jpg',
      );
    });

    test('sends for the ended session', () async {
      final repo = build({'id': 1});
      final row = MissingFeedback.fromJson(
        (_json['items']! as List).first as Map<String, dynamic>,
        fileUrl: Uri.tryParse,
      )!;
      await repo.send(row, message: ' Great ', isPositive: false);

      expect(requests.single.url.path, '/api/TeacherModule/feedback/send');
      expect(jsonDecode(requests.single.body), {
        'studentId': 19,
        'content': 'Great',
        'isPositive': false,
        'scheduleOccurrenceId': 1201,
        'sessionDate': '2026-12-28',
        'requireActiveSession': false,
      });
    });
  });

  test('photo: bare file name, path, full address or none', () async {
    Future<String?> photo(String? value) async {
      final row = {
        ...(_json['items']! as List).first as Map<String, dynamic>,
        'studentPhotoUrl': value,
      };
      final repo = MissingFeedbackRepositoryImpl(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          httpClient: MockClient(
            (_) async => jsonResponse({
              'items': [row],
            }),
          ),
        ),
        authRepository: FakeAuthRepository(),
      );
      final page = await repo.getPage(range: missingFeedbackDefaultRange());
      return page.items.single.studentPhotoUrl;
    }

    const full = 'https://api.test/uploads/students/a.jpg';
    expect(await photo('a.jpg'), full);
    expect(await photo('/uploads/students/a.jpg'), full);
    expect(await photo('https://cdn.test/a.jpg'), 'https://cdn.test/a.jpg');
    expect(await photo(null), isNull);
  });

  test('time passed label', () {
    MissingFeedback row(int d, int h) => MissingFeedback(
      occurrenceId: 1,
      studentId: 1,
      studentName: 'A',
      sessionDate: DateTime(2026),
      daysPassed: d,
      hoursPassed: h,
    );
    expect(row(0, 0).passedLabel, 'Less than an hour ago');
    expect(row(0, 1).passedLabel, '1 hour ago');
    expect(row(2, 0).passedLabel, '2 days ago');
  });

  test('parents are sent away from the route', () {
    final parent = AuthSession(
      signedIn: true,
      context: const AuthContext(contextKey: 'Parent:1', role: 'Parent'),
      contexts: const [],
    );
    expect(
      authRedirect(parent, AppRoutes.missingFeedbackPath),
      AppRoutes.parentHomePath,
    );
  });

  group('cubit', () {
    test('no student is skipped when rows were answered in between', () async {
      final repo = FakeMissingFeedbackRepo([
        for (var i = 0; i < 60; i++) missingRow(i),
      ]);
      final cubit = MissingFeedbackCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.items, hasLength(25));

      for (final row in cubit.state.items.take(3).toList()) {
        expect(await cubit.send(row, message: 'Hi', isPositive: true), isNull);
      }
      expect(cubit.state.total, 57);

      while (cubit.state.hasMore) {
        await cubit.loadMore();
      }
      expect(
        cubit.state.items.map((i) => i.studentId),
        [for (var i = 3; i < 60; i++) i],
      );
    });

    test('new rows on top do not stall paging', () async {
      final repo = FakeMissingFeedbackRepo([
        for (var i = 0; i < 80; i++) missingRow(i),
      ]);
      final cubit = MissingFeedbackCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      repo.items = [missingRow(900), missingRow(901), ...repo.items];

      var guard = 0;
      while (cubit.state.hasMore && guard++ < 10) {
        await cubit.loadMore();
      }
      expect(cubit.state.items, hasLength(80));
    });

    test('a failed send keeps the student', () async {
      final repo = FakeMissingFeedbackRepo([missingRow(1)])
        ..sendError = const NetworkException();
      final cubit = MissingFeedbackCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      expect(
        await cubit.send(missingRow(1), message: 'Hi', isPositive: true),
        isNotNull,
      );
      expect(cubit.state.items, hasLength(1));
    });

    test('load error, then retry', () async {
      final repo = FakeMissingFeedbackRepo([missingRow(1)])
        ..listError = const NetworkException();
      final cubit = MissingFeedbackCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.status, MissingFeedbackStatus.error);
      repo.listError = null;
      await cubit.load();
      expect(cubit.state.status, MissingFeedbackStatus.loaded);
    });
  });

  group('screens', () {
    late FakeMissingFeedbackRepo repo;
    late FakeDictationEngine engine;

    Future<void> pump(WidgetTester tester, String location) async {
      tester.view
        ..physicalSize = const Size(400, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      engine = FakeDictationEngine();
      final router = GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(
            path: AppRoutes.dashboardPath,
            builder: (_, _) => const DashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.missingFeedbackPath,
            name: AppRoutes.missingFeedback,
            builder: (_, _) => const MissingFeedbackScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<MissingFeedbackRepository>.value(value: repo),
            RepositoryProvider<FeedbackGuidelinesRepository>.value(
              value: FakeFeedbackGuidelines(),
            ),
            RepositoryProvider<InstituteRepository>.value(
              value: FakeInstitutes(),
            ),
            RepositoryProvider<UserRepository>.value(value: FakeUsers()),
            RepositoryProvider<SessionRepository>.value(
              value: FakeSessionsRepo([]),
            ),
            RepositoryProvider<ClassRepository>.value(
              value: FakeClassesRepo(),
            ),
            RepositoryProvider<SubjectRepository>.value(
              value: FakeSubjectsRepo(),
            ),
            RepositoryProvider<NotificationsRepository>.value(
              value: FakeNotificationsRepo(),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            builder: (_, child) =>
                DictationScope(engine: engine, child: child!),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Home card opens the list and recounts on return', (
      tester,
    ) async {
      repo = FakeMissingFeedbackRepo([
        missingRow(1, name: 'Ali Ali'),
        missingRow(2, name: 'Sara Ahmed'),
      ]);
      await pump(tester, AppRoutes.dashboardPath);
      expect(find.text('2 students · last 7 days'), findsOneWidget);

      await tester.tap(find.text('Missing feedback'));
      await tester.pumpAndSettle();
      expect(
        find.text('Computer · 28 Dec 2026 · 15:22 – 20:22'),
        findsOneWidget,
        reason: 'one header for both students',
      );

      await tester.tap(find.text('Ali Ali'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Needs attention'));
      await tester.enterText(find.byType(TextField).last, 'Please revise');
      await tester.pump();
      await tester.tap(find.text('Send to Parent'));
      await tester.pumpAndSettle();

      expect(repo.sent.single.message, 'Please revise');
      expect(repo.sent.single.isPositive, isFalse);
      expect(find.text('Ali Ali'), findsNothing);
      expect(find.text('Feedback sent to parent'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('1 student · last 7 days'), findsOneWidget);
    });

    testWidgets('no Home card when nothing is missing', (tester) async {
      repo = FakeMissingFeedbackRepo();
      await pump(tester, AppRoutes.dashboardPath);
      expect(find.text('Missing feedback'), findsNothing);
    });

    testWidgets('a failed send keeps the sheet and its text', (tester) async {
      repo = FakeMissingFeedbackRepo([missingRow(1, name: 'Ali Ali')])
        ..sendError = const NetworkException();
      await pump(tester, AppRoutes.missingFeedbackPath);
      await tester.tap(find.text('Ali Ali'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Well done');
      await tester.pump();
      await tester.tap(find.text('Send to Parent'));
      await tester.pumpAndSettle();
      expect(find.text('Well done'), findsOneWidget);

      repo.sendError = null;
      await tester.tap(find.text('Send to Parent'));
      await tester.pumpAndSettle();
      expect(repo.sent, hasLength(1));
      expect(find.text('All caught up'), findsOneWidget);
    });

    testWidgets('sending while dictating takes the spoken words', (
      tester,
    ) async {
      repo = FakeMissingFeedbackRepo([missingRow(1, name: 'Ali Ali')]);
      await pump(tester, AppRoutes.missingFeedbackPath);
      await tester.tap(find.text('Ali Ali'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DictationButton));
      await tester.pump();
      await tester.pump();
      engine
        ..say('great')
        ..finalOnStop = 'great work today';
      await tester.pump();
      await tester.tap(find.text('Send to Parent'));
      await tester.pumpAndSettle();
      expect(
        repo.sent.single.message.toLowerCase(),
        contains('great work today'),
      );
    });

    testWidgets('search waits for typing, scrolling loads the rest', (
      tester,
    ) async {
      repo = FakeMissingFeedbackRepo([
        for (var i = 0; i < 30; i++) missingRow(i, occurrenceId: i),
      ]);
      await pump(tester, AppRoutes.missingFeedbackPath);
      await tester.scrollUntilVisible(
        find.text('Student 29'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Student 29'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.calls.last.search, '');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(repo.calls.last.search, 'zzz');
      expect(find.text('No matches'), findsOneWidget);
    });
  });
}
