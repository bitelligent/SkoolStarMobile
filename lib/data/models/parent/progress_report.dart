import 'package:flutter/foundation.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';

/// A saved subject progress report for one period: the card header and the
/// parent-friendly notes the tutors' feedback was turned into.
@immutable
class ProgressReport {
  const ProgressReport({
    required this.subjectId,
    required this.subjectName,
    this.title = '',
    this.periodLabel = '',
    this.feedbackCount = 0,
    this.assignmentCount = 0,
    this.whatWentWell = '',
    this.nextFocus = '',
    this.parentSupport = const [],
    this.priorities = const [],
  });

  final String subjectId;
  final String subjectName;

  /// "Weekly Learning Report".
  final String title;

  /// "Weekly: 16 Nov 2026 – 22 Nov 2026".
  final String periodLabel;
  final int feedbackCount;
  final int assignmentCount;

  final String whatWentWell;
  final String nextFocus;

  /// "How you can help at home": one to three tips.
  final List<String> parentSupport;

  /// "Priorities ahead"; empty for short periods.
  final List<String> priorities;

  bool get hasNotes =>
      whatWentWell.isNotEmpty ||
      nextFocus.isNotEmpty ||
      parentSupport.isNotEmpty ||
      priorities.isNotEmpty;

  /// Whether this is [subject]'s report. Ids decide; the name is only a
  /// fallback for rows that come without one.
  bool isFor(StudentSubject subject) => subjectId.isNotEmpty
      ? subjectId == subject.id
      : subjectName.trim().toLowerCase() == subject.name.trim().toLowerCase();
}

/// The downloadable PDF of a saved report.
@immutable
class ReportPdf {
  const ReportPdf({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}
