import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/token_store.dart';
import 'package:skoolzstar/core/push/local_notifications.dart';
import 'package:skoolzstar/core/push/push_data.dart';
import 'package:skoolzstar/data/models/app_notification.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/data/repositories/device_token_repository.dart';

void main() {
  group('PushData', () {
    test('reads the four data keys', () {
      final d = PushData.fromMap(const {
        'notificationId': '123',
        'type': 'chat',
        'referenceType': 'ChatThread',
        'referenceId': '456',
      });
      expect(d.notificationId, '123');
      expect(d.kind, NotificationType.chat);
      expect(d.referenceId, '456');
    });

    test('tolerates numbers, blanks, a missing id and unknown types', () {
      final d = PushData.fromMap(const {
        'id': 7,
        'type': '',
        'referenceId': 9,
      });
      expect(d.notificationId, '7');
      expect(d.type, isNull);
      expect(d.referenceId, '9');
      expect(d.kind, NotificationType.other);
      expect(PushData.fromMap(const {}).kind, NotificationType.other);
      expect(
        PushData.fromMap(const {'type': 'homework'}).kind,
        NotificationType.other,
      );
    });

    test('falls back to referenceType when type is missing', () {
      expect(
        PushData.fromMap(const {'referenceType': 'TeacherObservation'}).kind,
        NotificationType.feedback,
      );
      expect(
        PushData.fromMap(const {'referenceType': 'LeaveApplication'}).kind,
        NotificationType.leave,
      );
      expect(
        PushData.fromMap(const {'referenceType': 'ChatThread'}).kind,
        NotificationType.chat,
      );
    });

    test('survives a round trip through a local notification payload', () {
      const d = PushData(notificationId: '1', type: 'leave', referenceId: '2');
      expect(LocalNotifications.decode(jsonEncode(d.toMap())), d);
      expect(LocalNotifications.decode(null), isNull);
      expect(LocalNotifications.decode('not json'), isNull);
      expect(LocalNotifications.decode('[1]'), isNull);
    });
  });

  group('DeviceTokenRepository', () {
    test('registers and removes with the documented bodies', () async {
      final calls = <http.Request>[];
      final api = ApiClient(
        baseUrl: 'https://api.test',
        httpClient: MockClient((r) async {
          calls.add(r);
          return http.Response('{"message":"Device token saved."}', 200);
        }),
        accessToken: () => 'jwt',
      );
      final repo = DeviceTokenRepositoryImpl(api);

      await repo.register('fcm-token-123', PushPlatform.ios);
      await repo.remove('fcm-token-123');

      expect(calls.map((c) => '${c.method} ${c.url.path}'), [
        'POST /api/DeviceTokens',
        'DELETE /api/DeviceTokens',
      ]);
      expect(jsonDecode(calls[0].body), {
        'token': 'fcm-token-123',
        'platform': 'ios',
      });
      expect(jsonDecode(calls[1].body), {'token': 'fcm-token-123'});
      expect(calls[0].headers['Authorization'], 'Bearer jwt');
    });
  });

  group('AuthRepository.logout', () {
    test('runs beforeLogout while the token is still stored', () async {
      final store = InMemoryTokenStore();
      await store.save(accessToken: 'jwt');
      String? tokenDuringHook;
      final repo = AuthRepositoryImpl(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          httpClient: MockClient((_) async => http.Response('', 200)),
        ),
        tokenStore: store,
        beforeLogout: () async => tokenDuringHook = store.accessToken,
      );

      await repo.logout();

      expect(tokenDuringHook, 'jwt');
      expect(store.accessToken, isNull);
      expect(repo.isSignedIn, isFalse);
    });

    test('a 401 inside beforeLogout does not loop or block', () async {
      final store = InMemoryTokenStore();
      await store.save(accessToken: 'expired');
      late AuthRepositoryImpl repo;
      var unauthorizedCalls = 0;
      final api = ApiClient(
        baseUrl: 'https://api.test',
        httpClient: MockClient((_) async => http.Response('', 401)),
        accessToken: () => store.accessToken,
        // Same handler the app installs.
        onUnauthorized: () async {
          unauthorizedCalls++;
          if (repo.isSignedIn) await repo.logout();
          return false;
        },
      );
      repo = AuthRepositoryImpl(
        apiClient: api,
        tokenStore: store,
        beforeLogout: () => DeviceTokenRepositoryImpl(api).remove('t'),
      );

      await repo.logout().timeout(const Duration(seconds: 2));

      expect(unauthorizedCalls, 1);
      expect(repo.isSignedIn, isFalse);
    });
  });
}
