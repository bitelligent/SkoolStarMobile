import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/storage/key_value_store.dart';
import 'package:skoolzstar/data/models/auth/auth_context.dart';
import 'package:skoolzstar/features/notifications/school_context_resolver.dart';
import 'package:skoolzstar/features/parent/common/children_cubit.dart';

import '../../fixtures/fixtures.dart' as fx;
import '../../helpers/fakes.dart';
import '../chat/chat_fakes.dart';
import '../parent/progress_fakes.dart';

final _schoolA = AuthContext.fromJson(fx.parentContext); // Parent:8
final _schoolB = AuthContext.fromJson({
  ...fx.parentContext,
  'contextKey': 'Parent:12',
  'instituteId': 12,
  'instituteName': 'Second School',
});

void main() {
  late FakeAuthRepository auth;
  late ChildrenCubit children;
  late List<String> requested;

  SchoolContextResolver resolver(Object? Function(String path) respond) {
    final api = ApiClient(
      baseUrl: 'https://api.test',
      httpClient: MockClient((r) async {
        requested.add(r.url.path);
        final body = respond(r.url.path);
        return body == null ? http.Response('', 404) : jsonResponse(body);
      }),
    );
    return SchoolContextResolver(api: api, auth: auth, children: children);
  }

  setUp(() async {
    requested = [];
    auth = FakeAuthRepository(
      context: _schoolA,
      contexts: [_schoolA, _schoolB],
    );
    children = ChildrenCubit(
      repository: FakeKids(),
      store: InMemoryKeyValueStore(),
      auth: auth,
    );
    await children.stream.firstWhere((s) => s is ChildrenLoaded);
  });

  tearDown(() => children.close());

  group('prepareLeave', () {
    test('switches to the request\'s school and selects its child', () async {
      final r = resolver(
        (_) => {'id': 88, 'instituteId': 12, 'studentId': 2, 'statusId': 2},
      );

      expect(await r.prepareLeave('88'), isTrue);

      expect(requested, ['/api/LeaveApplications/88']);
      expect(auth.selected, ['Parent:12']);
      expect(children.state.selectedChild?.id, '2');
    });

    test('stays put when the request is in the current school', () async {
      final r = resolver((_) => {'id': 88, 'instituteId': 8, 'studentId': 3});

      expect(await r.prepareLeave('88'), isTrue);

      expect(auth.selected, isEmpty);
      expect(children.state.selectedChild?.id, '3');
    });

    test('a missing request changes nothing', () async {
      final r = resolver((_) => null);

      expect(await r.prepareLeave('404'), isFalse);
      expect(auth.selected, isEmpty);
    });
  });

  group('findFeedbackThread', () {
    test('uses the current school when the feedback is there', () async {
      final chat = FakeChatRepository()..topicThreads['301'] = 'fb_1';

      expect(
        await resolver((_) => null).findFeedbackThread('301', chat),
        'fb_1',
      );
      expect(auth.selected, isEmpty);
    });

    test(
      'tries the parent\'s other schools and stays in the right one',
      () async {
        final chat = _ContextAwareChat(auth, found: {'Parent:12': 'fb_9'});

        expect(
          await resolver((_) => null).findFeedbackThread('301', chat),
          'fb_9',
        );
        expect(auth.selected, ['Parent:12']);
        expect(auth.session.value.contextKey, 'Parent:12');
      },
    );

    test('returns to the starting school when nobody has it', () async {
      final chat = _ContextAwareChat(auth, found: const {});

      expect(
        await resolver((_) => null).findFeedbackThread('301', chat),
        isNull,
      );
      expect(auth.selected, ['Parent:12', 'Parent:8']);
      expect(auth.session.value.contextKey, 'Parent:8');
    });
  });
}

/// Finds the feedback only while the matching school context is active.
class _ContextAwareChat extends FakeChatRepository {
  _ContextAwareChat(this.auth, {required this.found});

  final FakeAuthRepository auth;
  final Map<String, String> found;

  @override
  Future<String?> feedbackThreadIdFor(String topicId) async =>
      found[auth.session.value.contextKey];
}
