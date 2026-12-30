import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/storage/key_value_store.dart';
import 'package:skoolzstar/data/models/auth/auth_context.dart';
import 'package:skoolzstar/data/models/parent/progress_report.dart';
import 'package:skoolzstar/data/models/parent/report_period.dart';
import 'package:skoolzstar/data/models/parent/student_subject.dart';
import 'package:skoolzstar/data/repositories/parent/progress_report_repository.dart';
import 'package:skoolzstar/features/parent/common/children_cubit.dart';
import 'package:skoolzstar/features/parent/progress_report/progress_report_cubit.dart';
import 'package:skoolzstar/features/parent/progress_report/progress_report_screen.dart';

import '../../fixtures/fixtures.dart' as fx;
import '../../helpers/fakes.dart';
import 'progress_fakes.dart';

const _english = StudentSubject(id: '37', name: 'GCSE English Language');
const _maths = StudentSubject(id: '38', name: 'GCSE Mathematics');

ProgressReport _report(
  StudentSubject s, {
  String title = 'Weekly Learning Report',
  String well = 'Emma engaged well.',
  List<String> support = const ['Read a paragraph aloud.'],
  List<String> priorities = const [],
  String periodLabel = 'Weekly: 16 Nov 2026 – 22 Nov 2026',
}) => ProgressReport(
  subjectId: s.id,
  subjectName: s.name,
  title: title,
  periodLabel: periodLabel,
  feedbackCount: 2,
  assignmentCount: 1,
  whatWentWell: well,
  nextFocus: 'Proofreading.',
  parentSupport: support,
  priorities: priorities,
);

class _PdfCall {
  const _PdfCall(this.subjectId, this.period, this.range);
  final String subjectId;
  final ReportPeriod period;
  final ReportRange range;
}

class _Repo implements ProgressReportRepository {
  List<StudentSubject> subjects = const [_english, _maths];

  /// What the server has saved, per period.
  Map<ReportPeriod, List<ProgressReport>> saved = {};
  Object? subjectsError;
  Object? listError;
  Object? pdfError;
  Completer<void>? gate;
  final List<(ReportPeriod, ReportRange)> listCalls = [];
  final List<_PdfCall> pdfCalls = [];

  @override
  Future<List<StudentSubject>> getSubjects(
    String childId, {
    bool refresh = false,
  }) async {
    if (subjectsError != null) throw subjectsError!;
    return subjects;
  }

  @override
  Future<List<ProgressReport>> getReports({
    required String childId,
    required ReportPeriod period,
    required ReportRange range,
  }) async {
    listCalls.add((period, range));
    if (listError != null) throw listError!;
    return saved[period] ?? const [];
  }

  @override
  Future<ReportPdf> getPdf({
    required String childId,
    required String subjectId,
    required ReportPeriod period,
    required ReportRange range,
  }) async {
    pdfCalls.add(_PdfCall(subjectId, period, range));
    await gate?.future;
    if (pdfError != null) throw pdfError!;
    return ReportPdf(
      bytes: Uint8List.fromList([1, 2, 3]),
      fileName: '${period.apiValue}_$subjectId.pdf',
    );
  }
}

// Tuesday 17 Nov 2026.
final _today = DateTime(2026, 11, 17, 10);

void main() {
  group('ProgressReportCubit', () {
    late _Repo repo;

    ProgressReportCubit make({StudentSubject? initial}) => ProgressReportCubit(
      childId: '10',
      repository: repo,
      initialSubject: initial,
      clock: () => _today,
    );

    Future<ProgressReportCubit> loaded({StudentSubject? initial}) async {
      final c = make(initial: initial);
      addTearDown(c.close);
      await c.load();
      return c;
    }

    ProgressReportReady ready(ProgressReportCubit c) =>
        c.state as ProgressReportReady;

    setUp(() {
      repo = _Repo()
        ..saved = {
          ReportPeriod.weekly: [_report(_english)],
          ReportPeriod.monthly: [_report(_english), _report(_maths)],
          ReportPeriod.yearly: [_report(_maths)],
        };
    });

    test('asks once per period, over each period\'s dates', () async {
      await loaded();
      expect(
        {for (final (p, r) in repo.listCalls) p: '${r.apiStart}..${r.apiEnd}'},
        {
          ReportPeriod.weekly: '2026-11-16..2026-11-22',
          ReportPeriod.monthly: '2026-11-01..2026-11-30',
          ReportPeriod.sixMonths: '2026-05-18..2026-11-17',
          ReportPeriod.yearly: '2025-11-18..2026-11-17',
        },
      );
      expect(repo.listCalls, hasLength(4));
    });

    test(
      'offers only the periods that have a report for the subject',
      () async {
        final c = await loaded(initial: _english);
        expect(ready(c).periods, [ReportPeriod.weekly, ReportPeriod.monthly]);
        c.selectSubject(_maths);
        expect(ready(c).periods, [ReportPeriod.monthly, ReportPeriod.yearly]);
      },
    );

    test('shows the first period that has a report', () async {
      final c = await loaded(initial: _maths);
      expect(ready(c).activePeriod, ReportPeriod.monthly);
      expect(ready(c).report?.subjectId, '38');
    });

    test('a tapped period is used, a stale one falls back', () async {
      final c = await loaded(initial: _english);
      c.selectPeriod(ReportPeriod.monthly);
      expect(ready(c).activePeriod, ReportPeriod.monthly);
      // Maths has no weekly report: fall back instead of showing nothing.
      c.selectSubject(_maths);
      c.selectPeriod(ReportPeriod.weekly);
      expect(ready(c).activePeriod, ReportPeriod.monthly);
      expect(ready(c).report?.subjectId, '38');
    });

    test('a subject with nothing saved has no periods and no report', () async {
      repo.saved = {};
      final c = await loaded(initial: _english);
      expect(ready(c).periods, isEmpty);
      expect(ready(c).activePeriod, isNull);
      expect(ready(c).report, isNull);
      expect(ready(c).range, isNull);
      expect(ready(c).canDownload, isFalse);
    });

    test('opens on the subject the parent came from, by id or name', () async {
      expect(
        ready(
          await loaded(
            initial: const StudentSubject(id: '38', name: 'x'),
          ),
        ).subject,
        _maths,
      );
      expect(
        ready(
          await loaded(
            initial: const StudentSubject(
              id: '7',
              name: ' gcse english language ',
            ),
          ),
        ).subject,
        _english,
      );
    });

    test('otherwise opens on the first subject that has a report', () async {
      repo.saved = {
        ReportPeriod.monthly: [_report(_maths)],
      };
      expect(ready(await loaded()).subject, _maths);
      // An unknown subject does not block that.
      expect(
        ready(
          await loaded(
            initial: const StudentSubject(id: '99', name: 'Dance'),
          ),
        ).subject,
        _maths,
      );
    });

    test('nothing saved: a lone subject is chosen, several are not', () async {
      repo.saved = {};
      expect(ready(await loaded()).subject, isNull);
      repo.subjects = const [_maths];
      expect(ready(await loaded()).subject, _maths);
      repo.subjects = const [];
      expect(ready(await loaded()).subject, isNull);
    });

    test(
      'a failed load (subjects or any list) is an error; retry recovers',
      () async {
        repo.subjectsError = const NetworkException();
        final c = await loaded();
        expect(c.state, isA<ProgressReportError>());
        repo.subjectsError = null;
        repo.listError = const NotFoundException();
        await c.load();
        // The server's own message, not a generic one.
        expect(
          (c.state as ProgressReportError).message,
          const NotFoundException().message,
        );
        repo.listError = null;
        await c.load();
        expect(c.state, isA<ProgressReportReady>());
      },
    );

    test('download fetches the shown report\'s PDF', () async {
      repo.saved = {
        ReportPeriod.monthly: [
          _report(
            _english,
            periodLabel: 'Monthly: 01 Nov 2026 – 30 Nov 2026',
          ),
        ],
      };
      final c = await loaded(initial: _english);
      c.selectPeriod(ReportPeriod.monthly);
      final pdf = await c.download();
      expect(pdf?.fileName, 'Monthly_37.pdf');
      final call = repo.pdfCalls.single;
      expect(call.subjectId, '37');
      expect(call.period, ReportPeriod.monthly);
      expect(call.range.apiStart, '2026-11-01');
      expect(ready(c).downloading, isFalse);
      expect(ready(c).failure, isNull);
    });

    test('download asks for the dates of the report on screen', () async {
      // Today is in November, the latest saved report is October's.
      repo.saved = {
        ReportPeriod.monthly: [
          ProgressReport(
            subjectId: _english.id,
            subjectName: _english.name,
            periodLabel: 'Monthly: 01 Oct 2026 – 31 Oct 2026',
            whatWentWell: 'Good.',
          ),
        ],
      };
      final c = await loaded(initial: _english);
      await c.download();
      final range = repo.pdfCalls.single.range;
      expect(range.apiStart, '2026-10-01');
      expect(range.apiEnd, '2026-10-31');
    });

    test('a label without two dates gives no range', () {
      for (final label in [
        '',
        'Monthly',
        'Weekly: 23 Nov 2026',
        '1 Foo 2026 – 2 Foo 2026',
      ]) {
        expect(
          ProgressReport(
            subjectId: '1',
            subjectName: 'x',
            periodLabel: label,
          ).range,
          isNull,
          reason: label,
        );
      }
    });

    test(
      'download is ignored with nothing to download or while busy',
      () async {
        repo.saved = {};
        final empty = await loaded(initial: _english);
        expect(await empty.download(), isNull);
        expect(repo.pdfCalls, isEmpty);

        repo.saved = {
          ReportPeriod.weekly: [_report(_english)],
        };
        repo.gate = Completer<void>();
        final c = await loaded(initial: _english);
        final first = c.download();
        expect(ready(c).downloading, isTrue);
        expect(await c.download(), isNull);
        repo.gate!.complete();
        expect(await first, isNotNull);
        expect(repo.pdfCalls, hasLength(1));
      },
    );

    test('a failed download reports why and can be retried', () async {
      final c = await loaded(initial: _english);
      repo.pdfError = const NetworkException();
      expect(await c.download(), isNull);
      expect(ready(c).failure, isNotNull);
      expect(ready(c).downloading, isFalse);
      repo.pdfError = null;
      expect(await c.download(), isNotNull);
      expect(ready(c).failure, isNull);
    });

    test('closing mid-download does not throw', () async {
      repo.gate = Completer<void>();
      final c = await loaded(initial: _english);
      final pending = c.download();
      await c.close();
      repo.gate!.complete();
      expect(await pending, isNotNull);
    });
  });

  group('ProgressReportScreen', () {
    late _Repo repo;
    late ChildrenCubit children;
    late List<(Uint8List, String)> saved;
    var saveResult = true;

    setUp(() async {
      repo = _Repo()
        ..saved = {
          ReportPeriod.weekly: [_report(_english)],
          ReportPeriod.monthly: [
            _report(
              _english,
              title: 'Monthly Learning Report',
              support: const ['Tip one.', 'Tip two.'],
              priorities: const ['Essay plan'],
            ),
          ],
        };
      saved = [];
      saveResult = true;
      children = ChildrenCubit(
        repository: FakeKids(),
        store: InMemoryKeyValueStore(),
        auth: FakeAuthRepository(
          context: AuthContext.fromJson(fx.parentContext),
        ),
      );
      await children.stream.firstWhere((s) => s is ChildrenLoaded);
    });

    Future<void> pump(WidgetTester tester, {StudentSubject? subject}) async {
      tester.view
        ..physicalSize = const Size(390, 1200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepositoryProvider<ProgressReportRepository>.value(
          value: repo,
          child: BlocProvider<ChildrenCubit>.value(
            value: children,
            child: MaterialApp(
              home: ProgressReportScreen(
                subject: subject,
                save: (bytes, name) async {
                  saved.add((bytes, name));
                  return saveResult;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(children.close);
      });
    }

    testWidgets('shows only the periods with a report, and its notes', (
      tester,
    ) async {
      await pump(tester, subject: _english);
      expect(find.text('Weekly'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('6 Months'), findsNothing);
      expect(find.text('Yearly'), findsNothing);
      expect(find.text('Weekly Learning Report'), findsOneWidget);
      expect(find.text('Weekly: 16 Nov 2026 – 22 Nov 2026'), findsOneWidget);
      expect(find.text('2 feedback notes'), findsOneWidget);
      expect(find.text('1 assignment submitted'), findsOneWidget);
      expect(find.text('What went well'), findsOneWidget);
      expect(find.text('Emma engaged well.'), findsOneWidget);
      expect(find.text('Focus next'), findsOneWidget);
      expect(find.text('How you can help at home'), findsOneWidget);
      expect(find.text('Read a paragraph aloud.'), findsOneWidget);
      // Empty priorities are not shown (short periods), nor is anything
      // about generating.
      expect(find.text('Priorities ahead'), findsNothing);
      expect(find.textContaining('Generate'), findsNothing);
      expect(find.text('Download PDF'), findsOneWidget);
    });

    testWidgets('switching period swaps the report, with tips and priorities', (
      tester,
    ) async {
      await pump(tester, subject: _english);
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(find.text('Monthly Learning Report'), findsOneWidget);
      expect(find.text('•  Tip one.'), findsOneWidget);
      expect(find.text('•  Tip two.'), findsOneWidget);
      expect(find.text('Priorities ahead'), findsOneWidget);
      expect(find.text('Essay plan'), findsOneWidget);
      expect(find.text('Weekly Learning Report'), findsNothing);
    });

    testWidgets('a subject with no saved report waits for tutor notes', (
      tester,
    ) async {
      await pump(tester, subject: _maths);
      expect(find.text('Waiting for the first tutor notes'), findsOneWidget);
      expect(find.textContaining('GCSE Mathematics'), findsWidgets);
      expect(find.text('Weekly'), findsNothing);
      expect(find.text('Download PDF'), findsNothing);
    });

    testWidgets('no reports at all: pick a subject first', (tester) async {
      repo.saved = {};
      await pump(tester);
      expect(find.text('Choose a subject'), findsOneWidget);
      expect(find.text('Download PDF'), findsNothing);
    });

    testWidgets('no subjects: says so', (tester) async {
      repo.subjects = const [];
      await pump(tester);
      expect(find.text('No subjects yet'), findsOneWidget);
    });

    testWidgets('download fetches the PDF and hands it over', (tester) async {
      await pump(tester, subject: _english);
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Download PDF'));
      await tester.pumpAndSettle();
      expect(repo.pdfCalls.single.period, ReportPeriod.monthly);
      expect(saved.single.$2, 'Monthly_37.pdf');
      expect(saved.single.$1, [1, 2, 3]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a PDF that cannot be fetched or shared says so', (
      tester,
    ) async {
      await pump(tester, subject: _english);
      repo.pdfError = const NetworkException();
      await tester.tap(find.text('Download PDF'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(saved, isEmpty);
      // Let the first snackbar go; it would cover the button.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      repo.pdfError = null;
      saveResult = false;
      await tester.tap(find.text('Download PDF'));
      await tester.pumpAndSettle();
      expect(find.text('The report could not be saved.'), findsOneWidget);
    });

    testWidgets('a failed load shows an error with retry', (tester) async {
      repo.listError = const NetworkException();
      await pump(tester, subject: _english);
      expect(find.text('Retry'), findsOneWidget);
      repo.listError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Weekly Learning Report'), findsOneWidget);
    });

    testWidgets('back leaves the screen straight away', (tester) async {
      await tester.pumpWidget(
        RepositoryProvider<ProgressReportRepository>.value(
          value: repo,
          child: BlocProvider<ChildrenCubit>.value(
            value: children,
            child: MaterialApp(
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const ProgressReportScreen(subject: _english),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(children.close);
      });
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Progress report'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Progress report'), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });
  });
}
