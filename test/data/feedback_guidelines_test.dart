import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skoolstar_teacher_module/core/network/api_client.dart';
import 'package:skoolstar_teacher_module/core/network/api_exception.dart';
import 'package:skoolstar_teacher_module/data/mappers/feedback_mapper.dart';
import 'package:skoolstar_teacher_module/data/models/auth/auth_context.dart';
import 'package:skoolstar_teacher_module/data/repositories/feedback_guidelines_repository.dart';

import '../fixtures/fixtures.dart' as fx;
import '../helpers/fakes.dart';

void main() {
  group('feedbackGuidelinesFromJson', () {
    test('reads a plain list of titles in the order the school set', () {
      expect(
        feedbackGuidelinesFromJson(['Effort', 'Understanding', 'Homework']),
        ['Effort', 'Understanding', 'Homework'],
      );
    });

    test('reads objects by title, name or guidelineTitle', () {
      expect(
        feedbackGuidelinesFromJson([
          {'id': 1, 'title': 'Effort'},
          {'id': 2, 'name': 'Understanding'},
          {'id': 3, 'guidelineTitle': 'Homework'},
        ]),
        ['Effort', 'Understanding', 'Homework'],
      );
    });

    test('reads a list inside a wrapper object', () {
      for (final key in ['guidelines', 'items', 'titles', 'data']) {
        expect(
          feedbackGuidelinesFromJson({
            key: ['Effort'],
          }),
          ['Effort'],
          reason: key,
        );
      }
    });

    test('trims, and drops blanks, repeats and switched-off rows', () {
      expect(
        feedbackGuidelinesFromJson([
          '  Effort  ',
          '',
          '   ',
          'effort',
          {'title': 'Skipped', 'isActive': false},
          {'title': 'Kept', 'isActive': true},
          {'id': 9},
          5,
          null,
        ]),
        ['Effort', 'Kept'],
      );
    });

    test('anything unexpected is simply no guidelines', () {
      for (final bad in <Object?>[
        null,
        'text',
        7,
        <Object?>[],
        <String, Object?>{},
        {'guidelines': 'nope'},
      ]) {
        expect(feedbackGuidelinesFromJson(bad), isEmpty, reason: '$bad');
      }
    });
  });

  group('FeedbackGuidelinesRepositoryImpl', () {
    late List<http.Request> requests;
    late http.Response Function(http.Request) handler;

    FeedbackGuidelinesRepositoryImpl build({int? instituteId = 8}) {
      requests = [];
      return FeedbackGuidelinesRepositoryImpl(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          httpClient: MockClient((r) async {
            requests.add(r);
            return handler(r);
          }),
          timeout: const Duration(seconds: 2),
        ),
        authRepository: FakeAuthRepository(
          context: AuthContext.fromJson({
            ...fx.teacherContext,
            'instituteId': instituteId,
          }),
        ),
      );
    }

    test('asks for the signed-in institute and returns the titles', () async {
      handler = (_) => jsonResponse(['Effort', 'Understanding']);
      final titles = await build().getTitles();
      expect(titles, ['Effort', 'Understanding']);
      expect(requests.single.method, 'GET');
      expect(
        requests.single.url.path,
        '/api/Schools/8/subject-feedback-guidelines',
      );
    });

    test('one fetch serves every form; refresh asks again', () async {
      handler = (_) => jsonResponse(['Effort']);
      final repo = build();
      await repo.getTitles();
      await repo.getTitles();
      expect(requests, hasLength(1));
      await repo.getTitles(refresh: true);
      expect(requests, hasLength(2));
    });

    test('a failure is not cached, so a retry can succeed', () async {
      var fail = true;
      handler = (_) =>
          fail ? http.Response('nope', 500) : jsonResponse(['Effort']);
      final repo = build();
      await expectLater(repo.getTitles(), throwsA(isA<ApiException>()));
      fail = false;
      expect(await repo.getTitles(), ['Effort']);
    });

    test(
      'an account without an institute has no guidelines (no call)',
      () async {
        handler = (_) => jsonResponse(['Effort']);
        expect(await build(instituteId: null).getTitles(), isEmpty);
        expect(requests, isEmpty);
      },
    );

    test('no guidelines set is an empty list, not an error', () async {
      handler = (_) => jsonResponse(<Object?>[]);
      expect(await build().getTitles(), isEmpty);
    });
  });
}
