import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/api_endpoints.dart';
import 'package:skoolzstar/core/utils/json_utils.dart';
import 'package:skoolzstar/data/mappers/parent_mappers.dart';
import 'package:skoolzstar/data/models/auth/app_role.dart';
import 'package:skoolzstar/data/models/parent/guardian_profile.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/data/repositories/auth_scoped_cache.dart';

abstract interface class GuardianRepository {
  /// The signed-in parent's name and e-mail. [childId] is any linked child
  /// (the name is stored on the child's contact persons).
  /// A student gets the e-mail only: contact persons are their guardians.
  Future<GuardianProfile> getProfile({String? childId});
}

class GuardianRepositoryImpl extends AuthScopedCache
    implements GuardianRepository {
  GuardianRepositoryImpl({
    required ApiClient apiClient,
    required AuthRepository authRepository,
  }) : _api = apiClient,
       _auth = authRepository,
       super(authRepository);

  final ApiClient _api;
  final AuthRepository _auth;
  GuardianProfile? _cached;

  @override
  void clearCache() => _cached = null;

  @override
  Future<GuardianProfile> getProfile({String? childId}) async {
    final cached = _cached;
    if (cached != null && cached.name.isNotEmpty) return cached;

    final info = await _api.get(ApiEndpoints.manageInfo);
    final email = info is Json ? info.str('email') : '';

    var profile = GuardianProfile(name: '', email: email);
    if (childId != null && _auth.session.value.role != AppRole.student) {
      try {
        final people = await _api.get(
          ApiEndpoints.studentContactPersons(childId),
        );
        profile = guardianFromJson(people, email: email);
      } on Object {
        // The name is a nicety: fall back to the e-mail only.
      }
    }
    return _cached = profile;
  }
}
