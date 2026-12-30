import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/api_endpoints.dart';
import 'package:skoolzstar/core/network/api_exception.dart';
import 'package:skoolzstar/core/utils/json_utils.dart';
import 'package:skoolzstar/data/models/missing_feedback.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';

/// Inclusive, date-only range.
typedef DayRange = ({DateTime from, DateTime to});

/// The last 7 days including today: what Home counts and the list opens on.
DayRange missingFeedbackDefaultRange([DateTime? now]) {
  final n = now ?? DateTime.now();
  return (
    from: DateTime(n.year, n.month, n.day - 6),
    to: DateTime(n.year, n.month, n.day),
  );
}

/// Students the signed-in teacher still owes feedback. Throws `ApiException`.
abstract interface class MissingFeedbackRepository {
  /// [page] starts at 1.
  Future<MissingFeedbackPage> getPage({
    required DayRange range,
    String search = '',
    int page = 1,
    int pageSize = 25,
  });

  Future<void> send(
    MissingFeedback item, {
    required String message,
    required bool isPositive,
  });
}

class MissingFeedbackRepositoryImpl implements MissingFeedbackRepository {
  const MissingFeedbackRepositoryImpl({
    required ApiClient apiClient,
    required AuthRepository authRepository,
  }) : _api = apiClient,
       _auth = authRepository;

  final ApiClient _api;
  final AuthRepository _auth;

  @override
  Future<MissingFeedbackPage> getPage({
    required DayRange range,
    String search = '',
    int page = 1,
    int pageSize = 25,
  }) async {
    final instituteId = (await _auth.requireContext()).instituteId;
    final json = await _api.get(
      ApiEndpoints.missingFeedback,
      query: {
        'instituteId': ?instituteId,
        'from': dateOnly(range.from),
        'to': dateOnly(range.to),
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'pageSize': pageSize,
      },
    );
    if (json is! Json) throw const ParseException();
    final items = [
      for (final row in json.objects('items'))
        ?MissingFeedback.fromJson(row, fileUrl: _photoUrl),
    ];
    return MissingFeedbackPage(
      items: items,
      totalCount: json.integer('totalCount', items.length),
      hasNextPage: json.boolean('hasNextPage'),
    );
  }

  Uri? _photoUrl(String reference) =>
      _api.resolveFileUrl(ApiEndpoints.studentPhoto(reference));

  @override
  Future<void> send(
    MissingFeedback item, {
    required String message,
    required bool isPositive,
  }) => _api.post(
    ApiEndpoints.sendFeedback,
    body: {
      'studentId': item.studentId,
      'content': message.trim(),
      'isPositive': isPositive,
      'scheduleOccurrenceId': item.occurrenceId,
      'sessionDate': dateOnly(item.sessionDate),
      // These sessions are over; the server would otherwise expect a live one.
      'requireActiveSession': false,
    },
  );
}
