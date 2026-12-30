import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/data/models/parent/report_period.dart';
import 'package:skoolzstar/data/models/parent/student_subject.dart';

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

  static final RegExp _labelDate = RegExp(r'\d{1,2} [A-Za-z]{3} \d{4}');

  /// The dates this report covers, read from [periodLabel]: the server sends
  /// them nowhere else. `null` when the label does not hold two dates.
  ///
  /// The list answers with the latest saved report, often from an earlier
  /// week or month than today's, and the PDF is only found by these dates.
  ReportRange? get range {
    final dates = [
      for (final m in _labelDate.allMatches(periodLabel))
        DateFormat('d MMM yyyy', 'en_US').tryParse(m[0]!),
    ];
    if (dates case [final start?, final end?]) return ReportRange(start, end);
    return null;
  }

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
