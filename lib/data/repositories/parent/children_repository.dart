import 'package:flutter/foundation.dart';
import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/api_endpoints.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/data/mappers/parent_mappers.dart';
import 'package:skoolzstar/data/models/auth/app_role.dart';
import 'package:skoolzstar/data/models/auth/auth_session.dart';
import 'package:skoolzstar/data/models/parent/child.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/data/repositories/auth_scoped_cache.dart';

abstract interface class ChildrenRepository {
  /// Pupils linked to the signed-in parent; a signed-in student gets only
  /// themselves. Cached until [refresh] or sign-out
  /// / role change.
  Future<List<Child>> getChildren({bool refresh = false});
}

class ChildrenRepositoryImpl extends AuthScopedCache
    implements ChildrenRepository {
  ChildrenRepositoryImpl({
    required ApiClient apiClient,
    required AuthRepository authRepository,
  }) : _api = apiClient,
       _session = authRepository.session,
       super(authRepository);

  final ApiClient _api;
  final ValueListenable<AuthSession> _session;
  Future<List<Child>>? _cached;

  @override
  void clearCache() => _cached = null;

  @override
  Future<List<Child>> getChildren({bool refresh = false}) {
    if (refresh) _cached = null;
    return _cached ??= _fetch().catchError((Object e, StackTrace st) {
      _cached = null; // never cache a failure
      Error.throwWithStackTrace(e, st);
    });
  }

  Future<List<Child>> _fetch() async {
    final session = _session.value;
    if (session.role != AppRole.student) {
      return childrenFromJson(await _api.get(ApiEndpoints.myChildren));
    }
    final id = '${session.context!.studentId}';
    Object? json;
    try {
      json = await _api.get(ApiEndpoints.student(id));
    } on ForbiddenException {
      // Only the name and class are missing: the id is enough to go on.
    } on NotFoundException {
      // Same.
    }
    return [studentFromJson(json, id: id)];
  }
}
