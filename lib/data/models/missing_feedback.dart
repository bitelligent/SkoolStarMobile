import 'package:equatable/equatable.dart';
import 'package:skoolzstar/core/utils/json_utils.dart';

/// A student who still has no feedback from the teacher after an ended
/// session.
class MissingFeedback extends Equatable {
  const MissingFeedback({
    required this.occurrenceId,
    required this.studentId,
    required this.studentName,
    required this.sessionDate,
    this.studentPhotoUrl,
    this.startTime = '',
    this.endTime = '',
    this.sessionLabel = '',
    this.daysPassed = 0,
    this.hoursPassed = 0,
  });

  /// `null` when the row lacks what is needed to send feedback for it.
  /// [fileUrl] turns the photo reference into a full address.
  static MissingFeedback? fromJson(
    Json json, {
    required Uri? Function(String reference) fileUrl,
  }) {
    final occurrenceId = json.intOrNull('occurrenceId');
    final studentId = json.intOrNull('studentId');
    final date = json.dateOrNull('sessionDate');
    if (occurrenceId == null || studentId == null || date == null) return null;
    return MissingFeedback(
      occurrenceId: occurrenceId,
      studentId: studentId,
      studentName: json.str('studentName', 'Student'),
      studentPhotoUrl: fileUrl(json.str('studentPhotoUrl'))?.toString(),
      sessionDate: date,
      startTime: hhmm(json.strOrNull('startTime')),
      endTime: hhmm(json.strOrNull('endTime')),
      sessionLabel: json.str('sessionLabel', 'Session'),
      daysPassed: json.integer('daysPassed'),
      hoursPassed: json.integer('hoursPassed'),
    );
  }

  final int occurrenceId;
  final int studentId;
  final String studentName;
  final String? studentPhotoUrl;
  final DateTime sessionDate;
  final String startTime;
  final String endTime;
  final String sessionLabel;

  /// Time since the session ended: whole days plus the remaining hours.
  final int daysPassed;
  final int hoursPassed;

  String get sessionKey => '${occurrenceId}_${dateOnly(sessionDate)}';

  /// One student in one session.
  String get key => '${sessionKey}_$studentId';

  /// "1 day 19 hours ago".
  String get passedLabel {
    final parts = [
      if (daysPassed > 0) '$daysPassed ${daysPassed == 1 ? 'day' : 'days'}',
      if (hoursPassed > 0)
        '$hoursPassed ${hoursPassed == 1 ? 'hour' : 'hours'}',
    ];
    return parts.isEmpty ? 'Less than an hour ago' : '${parts.join(' ')} ago';
  }

  @override
  List<Object?> get props => [
    occurrenceId,
    studentId,
    studentName,
    studentPhotoUrl,
    sessionDate,
    startTime,
    endTime,
    sessionLabel,
    daysPassed,
    hoursPassed,
  ];
}

class MissingFeedbackPage {
  const MissingFeedbackPage({
    required this.items,
    required this.totalCount,
    required this.hasNextPage,
  });

  final List<MissingFeedback> items;
  final int totalCount;
  final bool hasNextPage;
}
