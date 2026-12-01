import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skoolstar_teacher_module/core/network/api_client.dart';
import 'package:skoolstar_teacher_module/core/network/api_exception.dart';
import 'package:skoolstar_teacher_module/data/mappers/parent_mappers.dart';
import 'package:skoolstar_teacher_module/data/models/auth/auth_context.dart';
import 'package:skoolstar_teacher_module/data/models/parent/report_period.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';
import 'package:skoolstar_teacher_module/data/repositories/parent/progress_report_repository.dart';

import '../fixtures/fixtures.dart' as fx;
import '../helpers/fakes.dart';

final _pdf = base64Encode(utf8.encode('%PDF-1.4 test'));

Map<String, Object?> _row({
  Object? subjectId = 37,
  String name = 'GCSE English Language',
  Object? report = _notes,
}) => {
  'subjectId': subjectId,
  'subjectName': name,
  'reportTitle': 'Weekly Learning Report',
  'periodLabel': 'Weekly: 16 Nov 2026 – 22 Nov 2026',
  'feedbackCount': 2,
  'assignmentCount': 0,
  'report': report,
};

const _notes = {
  'whatWentWell': ' Emma engaged well. ',
  'nextFocus': 'Proofreading practice.',
  'parentSupport': ['Read a paragraph aloud.', '  ', 'Check punctuation.'],
  'nextWeekPlan': <String>[],
};

String _d(ReportRange r) => '${r.apiStart}..${r.apiEnd}';

void main() {
  group('ReportPeriod.rangeOn', () {
    test('weekly is Monday to Sunday around any day of the week', () {
      // Mon 16 Nov 2026 … Sun 22 Nov 2026.
      for (final day in [16, 17, 20, 22]) {
        expect(
          _d(ReportPeriod.weekly.rangeOn(DateTime(2026, 11, day, 15))),
          '2026-11-16..2026-11-22',
          reason: 'day $day',
        );
      }
    });

    test('weekly can cross a month and a year', () {
      expect(
        _d(ReportPeriod.weekly.rangeOn(DateTime(2026, 12, 31))),
        '2026-12-28..2027-01-03',
      );
    });

    test('monthly is the calendar month, leap February included', () {
      expect(
        _d(ReportPeriod.monthly.rangeOn(DateTime(2026, 11, 17))),
        '2026-11-01..2026-11-30',
      );
      expect(
        _d(ReportPeriod.monthly.rangeOn(DateTime(2028, 2, 10))),
        '2028-02-01..2028-02-29',
      );
      expect(
        _d(ReportPeriod.monthly.rangeOn(DateTime(2026, 12, 31))),
        '2026-12-01..2026-12-31',
      );
    });

    test('six months and a year roll back from today', () {
      final today = DateTime(2026, 11, 17);
      expect(
        _d(ReportPeriod.sixMonths.rangeOn(today)),
        '2026-05-18..2026-11-17',
      );
      expect(_d(ReportPeriod.yearly.rangeOn(today)), '2025-11-18..2026-11-17');
    });

    test('rolling ranges clamp short months and leap days', () {
      expect(
        _d(ReportPeriod.sixMonths.rangeOn(DateTime(2026, 8, 31))),
        '2026-03-01..2026-08-31',
      );
      expect(
        _d(ReportPeriod.yearly.rangeOn(DateTime(2028, 2, 29))),
        '2027-03-01..2028-02-29',
      );
      expect(
        _d(ReportPeriod.sixMonths.rangeOn(DateTime(2026, 1, 15))),
        '2025-07-16..2026-01-15',
      );
    });

    test('uses the API\'s period names', () {
      expect(ReportPeriod.values.map((p) => p.apiValue), [
        'Weekly',
        'Monthly',
        'SixMonths',
        'Yearly',
      ]);
    });
  });

  group('ReportRange', () {
    test('is date only and swaps reversed ends', () {
      final r = ReportRange(
        DateTime(2026, 11, 22, 23),
        DateTime(2026, 11, 16, 1),
      );
      expect(_d(r), '2026-11-16..2026-11-22');
    });

    test('label shows the year once, or on both ends when they differ', () {
      expect(
        ReportRange(DateTime(2026, 11, 16), DateTime(2026, 11, 22)).label,
        'Nov 16 – Nov 22, 2026',
      );
      expect(
        ReportRange(DateTime(2026, 12, 28), DateTime(2027, 1, 3)).label,
        'Dec 28, 2026 – Jan 3, 2027',
      );
      expect(
        ReportRange(DateTime(2026, 11, 3), DateTime(2026, 11, 3)).label,
        'Nov 3, 2026',
      );
    });
  });

  group('progressReportsFromJson', () {
    test('reads the documented list row', () {
      final r = progressReportsFromJson([_row()]).single;
      expect(r.subjectId, '37');
      expect(r.subjectName, 'GCSE English Language');
      expect(r.title, 'Weekly Learning Report');
      expect(r.periodLabel, startsWith('Weekly:'));
      expect(r.feedbackCount, 2);
      expect(r.assignmentCount, 0);
      expect(r.whatWentWell, 'Emma engaged well.');
      expect(r.nextFocus, 'Proofreading practice.');
      expect(r.parentSupport, [
        'Read a paragraph aloud.',
        'Check punctuation.',
      ]);
      expect(r.priorities, isEmpty);
    });

    test('priorities come from nextWeekPlan', () {
      final r = progressReportsFromJson([
        _row(
          report: {
            ..._notes,
            'nextWeekPlan': ['Essay plan', 'Mock paper'],
          },
        ),
      ]).single;
      expect(r.priorities, ['Essay plan', 'Mock paper']);
    });

    test('a row with no notes is not a report', () {
      expect(
        progressReportsFromJson([
          _row(report: null),
          _row(report: <String, Object?>{}),
          _row(report: {'whatWentWell': '  ', 'parentSupport': <String>[]}),
        ]),
        isEmpty,
      );
    });

    test('tolerates notes on the row, a lone tip string and odd shapes', () {
      expect(
        progressReportsFromJson([
          {..._row(report: null), ..._notes, 'parentSupport': 'One tip'},
        ]).single.parentSupport,
        ['One tip'],
      );
      for (final bad in <Object?>[
        null,
        'x',
        5,
        <Object?>[],
        {'items': 3},
      ]) {
        expect(progressReportsFromJson(bad), isEmpty, reason: '$bad');
      }
    });

    test('matches a subject by id, falling back to the name', () {
      final byId = progressReportsFromJson([_row()]).single;
      expect(byId.isFor(const StudentSubject(id: '37', name: 'x')), isTrue);
      expect(
        byId.isFor(
          const StudentSubject(id: '38', name: 'GCSE English Language'),
        ),
        isFalse,
      );
      final noId = progressReportsFromJson([_row(subjectId: null)]).single;
      expect(
        noId.isFor(
          const StudentSubject(id: '9', name: ' gcse english language '),
        ),
        isTrue,
      );
      expect(noId.isFor(const StudentSubject(id: '9', name: 'Maths')), isFalse);
    });
  });

  group('reportPdfFromJson', () {
    test('decodes the PDF and keeps the file name', () {
      final r = reportPdfFromJson({'pdfBase64': _pdf, 'fileName': 'a.pdf'});
      expect(utf8.decode(r.bytes), '%PDF-1.4 test');
      expect(r.fileName, 'a.pdf');
    });

    test('names the file when the server does not', () {
      expect(
        reportPdfFromJson({'pdfBase64': _pdf}).fileName,
        'progress_report.pdf',
      );
    });

    test('a reply without a readable PDF is a parse error', () {
      for (final bad in <Object?>[
        null,
        'text',
        <Object?, Object?>{},
        {'pdfBase64': ''},
        {'pdfBase64': '***not base64***'},
      ]) {
        expect(
          () => reportPdfFromJson(bad),
          throwsA(isA<ParseException>()),
          reason: '$bad',
        );
      }
    });
  });

  group('ProgressReportRepositoryImpl', () {
    late List<http.Request> requests;
    late http.Response Function(http.Request) handler;

    ProgressReportRepositoryImpl build() {
      requests = [];
      return ProgressReportRepositoryImpl(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          httpClient: MockClient((r) async {
            requests.add(r);
            return handler(r);
          }),
          timeout: const Duration(seconds: 2),
        ),
        authRepository: FakeAuthRepository(
          context: AuthContext.fromJson(fx.parentContext),
        ),
      );
    }

    test('subjects: asks per child, caches, refresh refetches', () async {
      handler = (_) => jsonResponse([
        {'subjectId': 37, 'subjectName': 'GCSE English Language'},
        {'subjectId': 38, 'subjectName': 'GCSE Mathematics'},
      ]);
      final repo = build();
      final first = await repo.getSubjects('10');
      await repo.getSubjects('10');
      expect(first.map((s) => s.id), ['37', '38']);
      expect(requests, hasLength(1));
      expect(
        requests.single.url.path,
        '/api/TeacherModule/children/progress-report/subjects',
      );
      expect(requests.single.url.queryParameters, {'studentId': '10'});
      await repo.getSubjects('11');
      await repo.getSubjects('10', refresh: true);
      expect(requests, hasLength(3));
    });

    test('subjects: a failure is not cached', () async {
      var fail = true;
      handler = (_) => fail
          ? http.Response('nope', 500)
          : jsonResponse([
              {'subjectId': 1, 'subjectName': 'Art'},
            ]);
      final repo = build();
      await expectLater(repo.getSubjects('1'), throwsA(isA<ApiException>()));
      fail = false;
      expect(await repo.getSubjects('1'), hasLength(1));
    });

    test('reports: asks for the period, the dates and the child', () async {
      handler = (_) => jsonResponse([_row()]);
      final repo = build();
      final range = ReportPeriod.weekly.rangeOn(DateTime(2026, 11, 17));
      final reports = await repo.getReports(
        childId: '10',
        period: ReportPeriod.weekly,
        range: range,
      );
      expect(reports.single.subjectName, 'GCSE English Language');
      final req = requests.single;
      expect(req.method, 'GET');
      expect(req.url.path, '/api/TeacherModule/children/progress-report/list');
      expect(req.url.queryParameters, {
        'studentId': '10',
        'period': 'Weekly',
        'startDate': '2026-11-16',
        'endDate': '2026-11-22',
      });
    });

    test('reports are never cached', () async {
      handler = (_) => jsonResponse(<Object?>[]);
      final repo = build();
      for (var i = 0; i < 2; i++) {
        await repo.getReports(
          childId: '10',
          period: ReportPeriod.monthly,
          range: ReportPeriod.monthly.rangeOn(DateTime(2026, 11, 17)),
        );
      }
      expect(requests, hasLength(2));
    });

    test('pdf: asks for the subject too and decodes the file', () async {
      handler = (_) => jsonResponse({'pdfBase64': _pdf, 'fileName': 'w.pdf'});
      final repo = build();
      final pdf = await repo.getPdf(
        childId: '10',
        subjectId: '37',
        period: ReportPeriod.yearly,
        range: ReportPeriod.yearly.rangeOn(DateTime(2026, 11, 17)),
      );
      expect(pdf.fileName, 'w.pdf');
      final req = requests.single;
      expect(req.url.path, '/api/TeacherModule/children/progress-report');
      expect(req.url.queryParameters, {
        'studentId': '10',
        'subjectId': '37',
        'period': 'Yearly',
        'startDate': '2025-11-18',
        'endDate': '2026-11-17',
      });
    });

    test(
      'server errors surface their message (400) and permission (403)',
      () async {
        handler = (_) => http.Response(
          jsonEncode({'message': 'No report for this period.'}),
          400,
          headers: {'content-type': 'application/json'},
        );
        final repo = build();
        Future<void> call() => repo.getPdf(
          childId: '10',
          subjectId: '37',
          period: ReportPeriod.weekly,
          range: ReportPeriod.weekly.rangeOn(DateTime(2026, 11, 17)),
        );
        await expectLater(
          call(),
          throwsA(
            isA<ValidationException>().having(
              (e) => e.message,
              'message',
              'No report for this period.',
            ),
          ),
        );
        handler = (_) => http.Response('', 403);
        await expectLater(call(), throwsA(isA<ForbiddenException>()));
      },
    );
  });
}
