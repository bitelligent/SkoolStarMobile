import 'package:skoolstar_teacher_module/core/network/api_client.dart';
import 'package:skoolstar_teacher_module/core/network/api_endpoints.dart';
import 'package:skoolstar_teacher_module/data/mappers/parent_mappers.dart';
import 'package:skoolstar_teacher_module/data/models/parent/progress_report.dart';
import 'package:skoolstar_teacher_module/data/models/parent/report_period.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';
import 'package:skoolstar_teacher_module/data/repositories/auth_repository.dart';
import 'package:skoolstar_teacher_module/data/repositories/auth_scoped_cache.dart';

/// Subject progress reports the school has already saved. The app only reads
/// them; nothing here creates a report.
abstract interface class ProgressReportRepository {
  /// Subjects [childId] can have a report for.
  Future<List<StudentSubject>> getSubjects(
    String childId, {
    bool refresh = false,
  });

  /// Saved reports of every subject for [period] over [range]. There is no
  /// "which periods exist" call: a period is available when this is not empty
  /// for the subject.
  Future<List<ProgressReport>> getReports({
    required String childId,
    required ReportPeriod period,
    required ReportRange range,
  });

  /// The PDF of one subject's saved report.
  Future<ReportPdf> getPdf({
    required String childId,
    required String subjectId,
    required ReportPeriod period,
    required ReportRange range,
  });
}

class ProgressReportRepositoryImpl extends AuthScopedCache
    implements ProgressReportRepository {
  ProgressReportRepositoryImpl({
    required ApiClient apiClient,
    required AuthRepository authRepository,
  }) : _api = apiClient,
       super(authRepository);

  final ApiClient _api;
  final Map<String, Future<List<StudentSubject>>> _subjects = {};

  @override
  void clearCache() => _subjects.clear();

  @override
  Future<List<StudentSubject>> getSubjects(
    String childId, {
    bool refresh = false,
  }) {
    if (refresh) _subjects.remove(childId);
    return _subjects[childId] ??= _api
        .get(
          ApiEndpoints.progressReportSubjects,
          query: {'studentId': childId},
        )
        .then(studentSubjectsFromJson)
        .catchError((Object e, StackTrace st) {
          _subjects.remove(childId); // never cache a failure
          Error.throwWithStackTrace(e, st);
        });
  }

  /// Reports are never cached: tutors add them while the parent has the app
  /// open, and a stale "no report yet" would hide one.
  @override
  Future<List<ProgressReport>> getReports({
    required String childId,
    required ReportPeriod period,
    required ReportRange range,
  }) async => progressReportsFromJson(
    await _api.get(
      ApiEndpoints.progressReportList,
      query: {'studentId': childId, ..._window(period, range)},
    ),
  );

  @override
  Future<ReportPdf> getPdf({
    required String childId,
    required String subjectId,
    required ReportPeriod period,
    required ReportRange range,
  }) async => reportPdfFromJson(
    await _api.get(
      ApiEndpoints.progressReport,
      query: {
        'studentId': childId,
        'subjectId': subjectId,
        ..._window(period, range),
      },
    ),
  );

  static Map<String, String> _window(ReportPeriod period, ReportRange range) =>
      {
        'period': period.apiValue,
        'startDate': range.apiStart,
        'endDate': range.apiEnd,
      };
}
