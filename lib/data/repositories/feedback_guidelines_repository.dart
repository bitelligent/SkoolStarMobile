import 'package:skoolstar_teacher_module/core/network/api_client.dart';
import 'package:skoolstar_teacher_module/core/network/api_endpoints.dart';
import 'package:skoolstar_teacher_module/data/mappers/feedback_mapper.dart';
import 'package:skoolstar_teacher_module/data/repositories/auth_repository.dart';
import 'package:skoolstar_teacher_module/data/repositories/auth_scoped_cache.dart';

/// What the school wants teachers to cover in a subject feedback, so the
/// feedback is useful for the parent's progress report.
abstract interface class FeedbackGuidelinesRepository {
  /// Guideline titles of the signed-in teacher's institute, in the school's
  /// order. Empty when none are set. Throws `ApiException`.
  Future<List<String>> getTitles({bool refresh = false});
}

class FeedbackGuidelinesRepositoryImpl extends AuthScopedCache
    implements FeedbackGuidelinesRepository {
  FeedbackGuidelinesRepositoryImpl({
    required ApiClient apiClient,
    required AuthRepository authRepository,
  }) : _api = apiClient,
       _authRepository = authRepository,
       super(authRepository);

  final ApiClient _api;
  final AuthRepository _authRepository;

  /// Per institute; one fetch serves every feedback form of the session.
  final Map<int, Future<List<String>>> _titles = {};

  @override
  void clearCache() => _titles.clear();

  @override
  Future<List<String>> getTitles({bool refresh = false}) async {
    final id = (await _authRepository.requireContext()).instituteId;
    if (id == null) return const [];
    if (refresh) _titles.remove(id);
    return _titles.putIfAbsent(id, () => _fetch(id));
  }

  Future<List<String>> _fetch(int id) async {
    try {
      return feedbackGuidelinesFromJson(
        await _api.get(ApiEndpoints.feedbackGuidelines(id)),
      );
    } on Object {
      _titles.remove(id); // never cache a failure
      rethrow;
    }
  }
}
