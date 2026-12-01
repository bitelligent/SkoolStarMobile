import 'package:skoolstar_teacher_module/core/network/api_client.dart';
import 'package:skoolstar_teacher_module/core/network/api_endpoints.dart';
import 'package:skoolstar_teacher_module/data/mappers/parent_mappers.dart';
import 'package:skoolstar_teacher_module/data/models/parent/child.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';
import 'package:skoolstar_teacher_module/data/repositories/auth_repository.dart';
import 'package:skoolstar_teacher_module/data/repositories/auth_scoped_cache.dart';

abstract interface class ChildSubjectsRepository {
  /// Subjects [child] studies, in the server's order.
  Future<List<StudentSubject>> getForChild(Child child, {bool refresh = false});
}

class ChildSubjectsRepositoryImpl extends AuthScopedCache
    implements ChildSubjectsRepository {
  ChildSubjectsRepositoryImpl({
    required ApiClient apiClient,
    required AuthRepository authRepository,
  }) : _api = apiClient,
       super(authRepository);

  final ApiClient _api;
  final Map<String, Future<List<StudentSubject>>> _byChild = {};

  @override
  void clearCache() => _byChild.clear();

  @override
  Future<List<StudentSubject>> getForChild(
    Child child, {
    bool refresh = false,
  }) {
    // A child moving class must not see the old class' subjects.
    final key = '${child.id}:${child.classId ?? ''}';
    if (refresh) _byChild.remove(key);
    return _byChild[key] ??= _api
        .get(
          ApiEndpoints.studentSubjects(child.id),
          query: {if (child.classId != null) 'classId': child.classId},
        )
        .then(studentSubjectsFromJson)
        .catchError((Object e, StackTrace st) {
          _byChild.remove(key); // never cache a failure
          Error.throwWithStackTrace(e, st);
        });
  }
}
