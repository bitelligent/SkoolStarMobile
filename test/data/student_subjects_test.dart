import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skoolstar_teacher_module/core/network/api_client.dart';
import 'package:skoolstar_teacher_module/core/network/api_exception.dart';
import 'package:skoolstar_teacher_module/data/mappers/parent_mappers.dart';
import 'package:skoolstar_teacher_module/data/models/auth/auth_context.dart';
import 'package:skoolstar_teacher_module/data/models/parent/child.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';
import 'package:skoolstar_teacher_module/data/repositories/parent/child_subjects_repository.dart';

import '../fixtures/fixtures.dart' as fx;
import '../helpers/fakes.dart';

const Map<String, Object?> _body = {
  'studentId': 42,
  'classId': 10,
  'className': 'Year 9',
  'subjects': [
    {
      'subjectId': 7,
      'subjectName': 'Mathematics',
      'groupName': 'Core',
      'isMandatory': true,
    },
    {
      'subjectId': 12,
      'subjectName': 'Intro to science',
      'groupName': 'Science',
      'isMandatory': false,
    },
  ],
};

void main() {
  group('studentSubjectsFromJson', () {
    test('reads the documented payload in server order', () {
      final list = studentSubjectsFromJson(_body);
      expect(list.map((s) => s.id), ['7', '12']);
      expect(list.first.name, 'Mathematics');
      expect(list.first.groupName, 'Core');
      expect(list.first.isMandatory, isTrue);
      expect(list.last.isMandatory, isFalse);
    });

    test('skips rows without id or name, keeps a repeated subject once', () {
      final list = studentSubjectsFromJson({
        'subjects': [
          {'subjectId': 1, 'subjectName': 'Art'},
          {'subjectId': 1, 'subjectName': 'Art again'},
          {'subjectId': 2, 'subjectName': '  '},
          {'subjectName': 'No id'},
          {'subjectId': 3},
          'junk',
        ],
      });
      expect(list.map((s) => s.name), ['Art']);
    });

    test(
      'missing group/mandatory fall back; odd shapes give an empty list',
      () {
        final one = studentSubjectsFromJson({
          'subjects': [
            {'subjectId': 5, 'subjectName': 'PE'},
          ],
        }).single;
        expect(one.groupName, '');
        expect(one.isMandatory, isTrue);

        expect(studentSubjectsFromJson(null), isEmpty);
        expect(studentSubjectsFromJson('x'), isEmpty);
        expect(studentSubjectsFromJson({'subjects': 'x'}), isEmpty);
      },
    );

    test('accepts a bare list too', () {
      expect(
        studentSubjectsFromJson([
          {'subjectId': 9, 'subjectName': 'Music'},
        ]).single.name,
        'Music',
      );
    });

    test('the colour is stable and matches the calendar palette', () {
      const a = StudentSubject(id: '7', name: 'Maths');
      expect(a.color, const StudentSubject(id: '7', name: 'Other').color);
      expect(const StudentSubject(id: 'x', name: 'Odd id').color, isNotNull);
    });
  });

  test('my-children keeps a class id when the server sends one', () {
    final kids = childrenFromJson([
      {'studentId': 1, 'studentName': 'A', 'classId': 10},
      {'studentId': 2, 'studentName': 'B'},
    ]);
    expect(kids.first.classId, '10');
    expect(kids.last.classId, isNull);
  });

  group('ChildSubjectsRepositoryImpl', () {
    late List<http.Request> requests;
    late http.Response Function(http.Request) handler;

    ChildSubjectsRepositoryImpl build() {
      requests = [];
      return ChildSubjectsRepositoryImpl(
        apiClient: ApiClient(
          baseUrl: 'https://api.test',
          httpClient: MockClient((r) async {
            requests.add(r);
            return handler(r);
          }),
          timeout: const Duration(seconds: 2),
        ),
        authRepository: FakeAuthRepository(
          context: AuthContext.fromJson(fx.parentContext),
        ),
      );
    }

    const withClass = Child(id: '42', name: 'Z', classId: '10');
    const noClass = Child(id: '42', name: 'Z');

    test('asks for the child with its class and caches the answer', () async {
      handler = (_) => jsonResponse(_body);
      final repo = build();
      final first = await repo.getForChild(withClass);
      await repo.getForChild(withClass);
      expect(first, hasLength(2));
      expect(requests, hasLength(1));
      expect(requests.single.url.path, '/api/Students/42/subjects');
      expect(requests.single.url.queryParameters, {'classId': '10'});
    });

    test('leaves classId out when it is not known', () async {
      handler = (_) => jsonResponse(_body);
      final repo = build();
      await repo.getForChild(noClass);
      expect(requests.single.url.queryParameters, isEmpty);
    });

    test('a different class is a different request', () async {
      handler = (_) => jsonResponse(_body);
      final repo = build();
      await repo.getForChild(withClass);
      await repo.getForChild(withClass.copyWith(classId: '11'));
      expect(requests, hasLength(2));
    });

    test('refresh refetches; a failure is not cached', () async {
      var fail = true;
      handler = (_) => fail ? http.Response('nope', 404) : jsonResponse(_body);
      final repo = build();
      await expectLater(
        repo.getForChild(withClass),
        throwsA(isA<ApiException>()),
      );
      fail = false;
      expect(await repo.getForChild(withClass), hasLength(2));
      await repo.getForChild(withClass, refresh: true);
      expect(requests, hasLength(3));
    });
  });
}
