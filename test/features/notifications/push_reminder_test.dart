import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:skoolzstar/core/push/push_data.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/data/models/session_model.dart';
import 'package:skoolzstar/features/notifications/cubit/notifications_cubit.dart';
import 'package:skoolzstar/features/notifications/push_navigator.dart';
import 'package:skoolzstar/features/notifications/school_context_resolver.dart';

import '../../helpers/fakes.dart';
import '../../helpers/repo_fakes.dart';
import '../chat/chat_fakes.dart';

class _NoSchools implements SchoolContextResolver {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final (ref, place) in [
    ('1162', 'session public-1162 feedback'),
    ('999', 'notifications'),
  ]) {
    testWidgets('a tapped reminder push for $ref opens $place', (tester) async {
      final auth = FakeAuthRepository();
      final notifications = NotificationsCubit(
        repository: FakeNotificationsRepo(),
        auth: auth,
        pollInterval: Duration.zero,
      );
      final router = GoRouter(
        initialLocation: AppRoutes.dashboardPath,
        routes: [
          GoRoute(
            path: AppRoutes.dashboardPath,
            builder: (_, _) => const Text('home'),
          ),
          GoRoute(
            path: AppRoutes.notificationsPath,
            name: AppRoutes.notifications,
            builder: (_, _) => const Text('notifications'),
          ),
          GoRoute(
            path: '/session/:id',
            name: AppRoutes.sessionDetail,
            builder: (_, s) => Text(
              'session ${s.pathParameters['id']} '
              '${s.uri.queryParameters['tab']}',
            ),
          ),
        ],
      );
      final taps = StreamController<PushData>.broadcast();
      final navigator = PushNavigator(
        taps: taps.stream,
        router: router,
        session: auth.session,
        teacherChat: FakeChatRepository(),
        parentChat: FakeChatRepository(),
        notifications: notifications,
        schools: _NoSchools(),
        sessions: FakeSessionsRepo([
          Session(
            id: 'public-1162',
            teacherId: 't',
            occurrenceId: 1162,
            subjectIds: const [],
            classIds: const [],
            date: DateTime.now(),
            startTime: '10:00',
            endTime: '11:00',
          ),
        ]),
      )..start();
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      taps.add(
        PushData(
          type: 'feedback-reminder',
          referenceType: 'ClassScheduleOccurrence',
          referenceId: ref,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(place), findsOneWidget);

      // Not awaited: these finish outside the test's fake clock.
      unawaited(navigator.dispose());
      unawaited(notifications.close());
      unawaited(taps.close());
    });
  }
}
