import 'package:equatable/equatable.dart';
import 'package:skoolzstar/data/models/app_notification.dart';

/// The `data` block of a push, or the payload of a local notification the app
/// showed for one.
///
/// This is the only place that knows the backend's key names, so a rename on
/// the server changes one line here. Every value arrives as a string.
// Confirmed by backend: all four keys are always present as strings; an
// empty string means "no reference" (read here as null).
class PushData extends Equatable {
  const PushData({
    this.notificationId,
    this.type,
    this.referenceType,
    this.referenceId,
  });

  /// Tolerant of missing keys and non-string values.
  factory PushData.fromMap(Map<String, dynamic> data) => PushData(
    notificationId: _str(data['notificationId']) ?? _str(data['id']),
    type: _str(data['type']),
    referenceType: _str(data['referenceType']),
    referenceId: _str(data['referenceId']),
  );

  /// Id for `POST /api/Notifications/{id}/read`, when the push carries one.
  final String? notificationId;

  /// `chat` | `feedback` | `leave` | `feedback-reminder` (anything else opens the list).
  final String? type;

  /// `ChatThread` | `TeacherObservation` | `LeaveApplication` |
  /// `ClassScheduleOccurrence`.
  final String? referenceType;

  /// Id of the thread / observation / leave application.
  final String? referenceId;

  /// Same mapping as the in-app list: `type` wins, `referenceType` is the
  /// fallback for a generic or missing type.
  NotificationType get kind {
    final parsed = NotificationType.parse(type);
    if (parsed != NotificationType.other) return parsed;
    return switch (referenceType?.toLowerCase()) {
      'chatthread' => NotificationType.chat,
      'teacherobservation' => NotificationType.feedback,
      'leaveapplication' => NotificationType.leave,
      'classscheduleoccurrence' => NotificationType.feedbackReminder,
      _ => NotificationType.other,
    };
  }

  Map<String, String> toMap() => {
    if (notificationId != null) 'notificationId': notificationId!,
    if (type != null) 'type': type!,
    if (referenceType != null) 'referenceType': referenceType!,
    if (referenceId != null) 'referenceId': referenceId!,
  };

  static String? _str(Object? v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  @override
  List<Object?> get props => [notificationId, type, referenceType, referenceId];
}
