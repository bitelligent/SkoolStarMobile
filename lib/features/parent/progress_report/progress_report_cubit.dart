import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:skoolstar_teacher_module/core/bloc/safe_cubit.dart';
import 'package:skoolstar_teacher_module/core/network/error_message.dart';
import 'package:skoolstar_teacher_module/data/models/parent/progress_report.dart';
import 'package:skoolstar_teacher_module/data/models/parent/report_period.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';
import 'package:skoolstar_teacher_module/data/repositories/parent/progress_report_repository.dart';

part 'progress_report_cubit.freezed.dart';

@freezed
sealed class ProgressReportState with _$ProgressReportState {
  const factory ProgressReportState.loading() = ProgressReportLoading;
  const factory ProgressReportState.error(String message) = ProgressReportError;

  const factory ProgressReportState.ready({
    required List<StudentSubject> subjects,

    /// The day the period windows were worked out on.
    required DateTime asOf,

    /// What the server has saved, per period (every subject).
    required Map<ReportPeriod, List<ProgressReport>> saved,

    /// `null` until the parent picks (or arrives with) a subject.
    StudentSubject? subject,

    /// The period the parent tapped; see `activePeriod` for the one shown.
    ReportPeriod? period,
    @Default(false) bool downloading,

    /// Why the last download failed.
    String? failure,
  }) = ProgressReportReady;
}

extension ProgressReportReadyX on ProgressReportReady {
  ProgressReport? _reportFor(ReportPeriod p) {
    final s = subject;
    if (s == null) return null;
    for (final r in saved[p] ?? const <ProgressReport>[]) {
      if (r.isFor(s)) return r;
    }
    return null;
  }

  /// Periods that have a saved report for the subject; only these are
  /// offered, never a fixed set of four.
  List<ReportPeriod> get periods => [
    for (final p in ReportPeriod.values)
      if (_reportFor(p) != null) p,
  ];

  /// The tapped period if it has a report, else the first that does.
  ReportPeriod? get activePeriod {
    final available = periods;
    if (available.isEmpty) return null;
    return available.contains(period) ? period : available.first;
  }

  ProgressReport? get report {
    final p = activePeriod;
    return p == null ? null : _reportFor(p);
  }

  ReportRange? get range => activePeriod?.rangeOn(asOf);

  bool get canDownload => report != null && !downloading;
}

/// Shows a child's saved subject progress reports: which periods have one is
/// decided by the server's answers, and the PDF is fetched on demand.
class ProgressReportCubit extends SafeCubit<ProgressReportState> {
  ProgressReportCubit({
    required this.childId,
    required ProgressReportRepository repository,
    this.initialSubject,
    DateTime Function()? clock,
  }) : _repo = repository,
       _now = clock ?? DateTime.now,
       super(const ProgressReportState.loading());

  final String childId;

  /// The subject the parent came from (e.g. a card on the dashboard).
  final StudentSubject? initialSubject;
  final ProgressReportRepository _repo;
  final DateTime Function() _now;

  Future<void> load({bool refresh = false}) async {
    emit(const ProgressReportState.loading());
    final asOf = _now();
    try {
      // The list call takes no subject, so one call per period covers every
      // subject and a subject switch needs no further requests.
      final subjectsCall = _repo.getSubjects(childId, refresh: refresh);
      final listCalls = Future.wait([
        for (final p in ReportPeriod.values)
          _repo.getReports(childId: childId, period: p, range: p.rangeOn(asOf)),
      ]);
      // Awaited together so a failure is the server's own error (a record's
      // `.wait` would wrap it and lose its message).
      await Future.wait<Object?>([subjectsCall, listCalls]);
      final subjects = await subjectsCall;
      final lists = await listCalls;
      if (isClosed) return;
      final saved = {
        for (final (i, p) in ReportPeriod.values.indexed) p: lists[i],
      };
      emit(
        ProgressReportState.ready(
          subjects: subjects,
          asOf: asOf,
          saved: saved,
          subject: _initial(subjects, saved),
        ),
      );
    } on Object catch (e, st) {
      if (!isClosed) emit(ProgressReportState.error(errorMessage(e, st)));
    }
  }

  /// The subject the parent came from, matched by id then by name (other
  /// screens do not always know the report API's ids); otherwise the first
  /// subject that has a report, so the screen opens on something to read.
  StudentSubject? _initial(
    List<StudentSubject> subjects,
    Map<ReportPeriod, List<ProgressReport>> saved,
  ) {
    final wanted = initialSubject;
    if (wanted != null) {
      for (final s in subjects) {
        if (s.id == wanted.id) return s;
      }
      final name = _norm(wanted.name);
      for (final s in subjects) {
        if (_norm(s.name) == name) return s;
      }
    }
    final reports = [for (final list in saved.values) ...list];
    for (final s in subjects) {
      if (reports.any((r) => r.isFor(s))) return s;
    }
    return subjects.length == 1 ? subjects.first : null;
  }

  static String _norm(String s) => s.trim().toLowerCase();

  void selectSubject(StudentSubject subject) {
    final s = state;
    if (s is ProgressReportReady) {
      emit(s.copyWith(subject: subject, failure: null));
    }
  }

  void selectPeriod(ReportPeriod period) {
    final s = state;
    if (s is ProgressReportReady) {
      emit(s.copyWith(period: period, failure: null));
    }
  }

  /// Fetches the PDF of the report on screen; `null` when there is none or
  /// the fetch failed (then [ProgressReportReady.failure] says why).
  Future<ReportPdf?> download() async {
    final s = state;
    final subject = s is ProgressReportReady ? s.subject : null;
    final period = s is ProgressReportReady ? s.activePeriod : null;
    if (s is! ProgressReportReady || !s.canDownload) return null;
    emit(s.copyWith(downloading: true, failure: null));
    try {
      final pdf = await _repo.getPdf(
        childId: childId,
        subjectId: subject!.id,
        period: period!,
        range: period.rangeOn(s.asOf),
      );
      if (!isClosed) {
        emit((state as ProgressReportReady).copyWith(downloading: false));
      }
      return pdf;
    } on Object catch (e, st) {
      if (!isClosed) {
        emit(
          (state as ProgressReportReady).copyWith(
            downloading: false,
            failure: errorMessage(e, st),
          ),
        );
      }
      return null;
    }
  }
}
