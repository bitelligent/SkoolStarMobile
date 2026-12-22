import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:skoolzstar/core/network/error_message.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/data/mappers/chat_mapper.dart';
import 'package:skoolzstar/data/models/app_notification.dart';
import 'package:skoolzstar/data/repositories/chat_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolzstar/features/chat/chat_perspective.dart';
import 'package:skoolzstar/features/notifications/school_context_resolver.dart';

/// Opens what a notification is about: the 1-to-1 chat or the feedback thread,
/// in the module of the signed-in role. Unknown kinds do nothing.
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
    case NotificationType.leave:
    case NotificationType.other:
      return;
  }
}

/// The app-wide resolver, or `null` where none is provided (tests).
SchoolContextResolver? _schoolsOf(BuildContext context) {
  try {
    return context.read<SchoolContextResolver>();
  } on Object {
    return null;
  }
}
