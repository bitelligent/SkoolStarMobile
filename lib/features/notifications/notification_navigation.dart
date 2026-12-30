import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:skoolzstar/core/network/error_message.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/data/mappers/chat_mapper.dart';
import 'package:skoolzstar/data/models/app_notification.dart';
import 'package:skoolzstar/data/models/session_model.dart';
import 'package:skoolzstar/data/repositories/chat_repository.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolzstar/features/chat/chat_perspective.dart';
import 'package:skoolzstar/features/notifications/reminder_session.dart';
import 'package:skoolzstar/features/notifications/school_context_resolver.dart';

/// Opens what a notification is about: the 1-to-1 chat, the feedback thread or
/// the class session, in the module of the signed-in role. Unknown kinds do nothing.
Future<void> openNotification(
  BuildContext context,
  AppNotification n,
) async {
  final perspective = ChatPerspectiveScope.of(context);
  final schools = _schoolsOf(context);
  if (n.type == NotificationType.leave) {
    // Leave is a parent feature; the list itself shows the updated request.
    if (!perspective.isParent) return;
    final ref = n.referenceId;
    if (schools != null && ref != null && ref.isNotEmpty) {
      try {
        await schools.prepareLeave(ref); // its school + child
      } on Object {
        // Open the list in the current school anyway.
      }
      if (!context.mounted) return;
    }
    await context.pushNamed(AppRoutes.parentLeave);
    return;
  }
  if (n.type == NotificationType.feedbackReminder) {
    if (!perspective.isParent) await _openReminder(context, n);
    return;
  }
  final refId = n.referenceId;
  if (refId == null || refId.isEmpty) return;

  switch (n.type) {
    case NotificationType.chat:
      final serverId = int.tryParse(refId);
      if (serverId == null) return;
      await context.pushNamed(
        perspective.directRouteName,
        pathParameters: {'id': directThreadId(serverId)},
      );
    case NotificationType.feedback:
      final repo = context.read<ChatRepository>();
      final messenger = ScaffoldMessenger.maybeOf(context);
      final String? threadId;
      try {
        // A parent's feedback may belong to another of their schools.
        threadId = schools != null && perspective.isParent
            ? await schools.findFeedbackThread(refId, repo)
            : await repo.feedbackThreadIdFor(refId);
      } on Object catch (e, st) {
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(errorMessage(e, st))));
        return;
      }
      if (!context.mounted) return;
      if (threadId == null) {
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('This feedback is no longer available.'),
            ),
          );
        return;
      }
      await context.pushNamed(
        perspective.feedbackRouteName,
        pathParameters: {'id': threadId},
      );
    case NotificationType.feedbackReminder:
    case NotificationType.other:
    case NotificationType.leave:
      return;
  }
}

/// Opens the ended session on its Feedback tab. Without a session to open, the
/// schedule is the next best place to find it.
Future<void> _openReminder(BuildContext context, AppNotification n) async {
  final repo = context.read<SessionRepository>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  void say(String text) => messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  final Session? session;
  try {
    session = await findReminderSession(
      repo,
      n.referenceId,
      around: n.createdAt,
    );
  } on Object catch (e, st) {
    say(errorMessage(e, st));
    return;
  }
  if (!context.mounted) return;
  if (session == null) {
    say('That session is no longer available. Here is your schedule.');
    context.goNamed(AppRoutes.schedule);
    return;
  }
  await context.pushNamed(
    AppRoutes.sessionDetail,
    pathParameters: {'id': session.id},
    queryParameters: feedbackTabQuery,
  );
}

/// The app-wide resolver, or `null` where none is provided (tests).
SchoolContextResolver? _schoolsOf(BuildContext context) {
  try {
    return context.read<SchoolContextResolver>();
  } on Object {
    return null;
  }
}
