import 'package:skoolzstar/core/bloc/safe_cubit.dart';
import 'package:skoolzstar/data/repositories/missing_feedback_repository.dart';

/// How many students miss feedback in the default range (the Home card).
class MissingFeedbackCountCubit extends SafeCubit<int> {
  MissingFeedbackCountCubit(this._repo) : super(0);

  final MissingFeedbackRepository _repo;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    try {
      final page = await _repo.getPage(
        range: missingFeedbackDefaultRange(),
        pageSize: 1,
      );
      if (generation == _generation) emit(page.totalCount);
    } on Object {
      // Secondary on Home: keep the last known count.
    }
  }
}
