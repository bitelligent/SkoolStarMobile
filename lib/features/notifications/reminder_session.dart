import 'package:skoolzstar/data/models/session_model.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';

/// `SessionDetailScreen` tab a feedback reminder opens.
const Map<String, String> feedbackTabQuery = {'tab': 'feedback'};

/// The session a feedback reminder is about, or `null` when it is gone.
///
/// Reminders carry the numeric occurrence id while the session route takes the
/// public one, so the session is looked up in the week before the reminder
/// ([around]; a push is tapped at an unknown time, hence the whole week).
Future<Session?> findReminderSession(
  SessionRepository sessions,
  String? occurrenceId, {
  required DateTime around,
}) async {
  if (occurrenceId == null || occurrenceId.isEmpty) return null;
  final near = await sessions.getBetween(
    DateTime(around.year, around.month, around.day - 7),
    DateTime(around.year, around.month, around.day + 1),
  );
  return near.where((s) => '${s.occurrenceId}' == occurrenceId).firstOrNull;
}
