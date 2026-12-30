import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:skoolzstar/core/push/push_data.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/data/mappers/chat_mapper.dart';
import 'package:skoolzstar/data/models/app_notification.dart';
import 'package:skoolzstar/data/models/auth/app_role.dart';
import 'package:skoolzstar/data/models/auth/auth_session.dart';
import 'package:skoolzstar/data/repositories/chat_repository.dart';
import 'package:skoolzstar/features/notifications/cubit/notifications_cubit.dart';
import 'package:skoolzstar/data/repositories/session_repository.dart';
import 'package:skoolzstar/features/notifications/reminder_session.dart';
import 'package:skoolzstar/features/notifications/school_context_resolver.dart';

/// Turns a tapped push into navigation.
///
/// A tap is held until the user is signed in with a role and the router has
/// left the splash / login / role screens (a cold start, or a tap that
/// arrives signed out), then opened in the active module:
///
/// | type       | opens                                            |
/// | ---------- | ------------------------------------------------ |
/// | `chat`     | the 1-to-1 chat thread                           |
/// | `feedback` | the feedback thread of the teacher observation   |
/// | `leave`    | the parent's leave requests (list shows status)  |
/// | `feedback-reminder` | the ended session, on its Feedback tab  |
/// | other      | the notifications list                           |
///
/// The tapped notification is marked read.
class PushNavigator {
  PushNavigator({
    required Stream<PushData> taps,
    required GoRouter router,
    required ValueListenable<AuthSession> session,
    required ChatRepository teacherChat,
    required ChatRepository parentChat,
    required NotificationsCubit notifications,
    required SchoolContextResolver schools,
    required SessionRepository sessions,
  }) : _schools = schools,
       _sessions = sessions,
       _router = router,
       _session = session,
       _teacherChat = teacherChat,
       _parentChat = parentChat,
       _notifications = notifications,
       _taps = taps;

  final GoRouter _router;
  final ValueListenable<AuthSession> _session;
  final ChatRepository _teacherChat;
  final ChatRepository _parentChat;
  final NotificationsCubit _notifications;
  final SchoolContextResolver _schools;
  final SessionRepository _sessions;
  final Stream<PushData> _taps;
  StreamSubscription<PushData>? _sub;

  /// Begins handling taps. Call once.
  void start() {
    if (_sub != null) return;
    _sub = _taps.listen(_onTap);
    _session.addListener(_flush);
    _router.routerDelegate.addListener(_flush);
  }

  /// Latest tap not opened yet (only the newest matters).
  PushData? _pending;
  bool _opening = false;

  void _onTap(PushData data) {
    _pending = data;
    _flush();
  }

  bool get _ready {
    if (_session.value.role == null) return false;
    final String location;
    try {
      location = _router.routerDelegate.currentConfiguration.uri.path;
    } on Object {
      return false;
    }
    return location != AppRoutes.splashPath &&
        location != AppRoutes.loginPath &&
        location != AppRoutes.selectRolePath;
  }

  void _flush() {
    final data = _pending;
    if (data == null || _opening || !_ready) return;
    _pending = null;
    _opening = true;
    // Not inside the router's own notification: it may be mid-redirect.
    scheduleMicrotask(() async {
      try {
        _markRead(data);
        await _open(data);
      } on Object catch (e) {
        debugPrint('Opening push failed: $e');
      } finally {
        _opening = false;
        if (_pending != null) _flush();
      }
    });
  }

  /// Runs alongside navigation; the badge is re-read once the server has
  /// recorded the read.
  void _markRead(PushData data) {
    // The saved notification's numeric id (sent as a string).
    final id = int.tryParse(data.notificationId ?? '')?.toString();
    final ref = data.referenceId;
    unawaited(() async {
      if (id != null) {
        await _notifications.markRead(id);
      } else if (ref != null) {
        // No id in the push: mark what it is about instead.
        await _notifications.markRelatedRead(
          type: data.kind,
          referenceIds: {ref},
        );
      }
      await _notifications.refreshCount();
    }());
  }

  /// Opens the item, switching a parent to its school first where the
  /// backend requires it (see [SchoolContextResolver]).
  Future<void> _open(PushData data) async {
    final parent = _session.value.role == AppRole.parent;
    final ref = data.referenceId;

    switch (data.kind) {
      case NotificationType.chat:
        final serverId = int.tryParse(ref ?? '');
        if (serverId == null) return _openList(parent);
        _push(
          parent ? AppRoutes.parentDirectChat : AppRoutes.directChat,
          {'id': directThreadId(serverId)},
        );
      case NotificationType.feedback:
        if (ref == null) return _openList(parent);
        // referenceId is the teacher observation (= feedback) id.
        final threadId = parent
            ? await _schools.findFeedbackThread(ref, _parentChat)
            : await _teacherChat.feedbackThreadIdFor(ref);
        if (threadId == null) return _openList(parent);
        _push(
          parent ? AppRoutes.parentFeedbackChat : AppRoutes.feedbackChat,
          {'id': threadId},
        );
      case NotificationType.leave:
        // Leave decisions go to parents; requests go to admins (web only).
        if (!parent || ref == null) return _openList(parent);
        await _schools.prepareLeave(ref);
        _push(AppRoutes.parentLeave);
      case NotificationType.feedbackReminder:
        // Sent to teachers only.
        if (parent) return _openList(parent);
        final session = await findReminderSession(
          _sessions,
          ref,
          around: DateTime.now(),
        );
        if (session == null) return _openList(parent);
        _push(AppRoutes.sessionDetail, {'id': session.id}, feedbackTabQuery);
      case NotificationType.other:
        _openList(parent);
    }
  }

  /// Not awaited: a push future only completes when the screen is popped.
  void _push(
    String name, [
    Map<String, String> params = const {},
    Map<String, String> query = const {},
  ]) => unawaited(
    _router.pushNamed(name, pathParameters: params, queryParameters: query),
  );

  void _openList(bool parent) {
    final name = parent
        ? AppRoutes.parentNotifications
        : AppRoutes.notifications;
    final path = parent
        ? AppRoutes.parentNotificationsPath
        : AppRoutes.notificationsPath;
    // Already on the list: it refreshes from the badge change.
    if (_router.routerDelegate.currentConfiguration.uri.path == path) return;
    _push(name);
  }

  Future<void> dispose() async {
    _session.removeListener(_flush);
    _router.routerDelegate.removeListener(_flush);
    await _sub?.cancel();
  }
}
