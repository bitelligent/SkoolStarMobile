import 'package:flutter/foundation.dart';
import 'package:skoolstar_teacher_module/core/bloc/safe_cubit.dart';
import 'package:skoolstar_teacher_module/core/network/error_message.dart';
import 'package:skoolstar_teacher_module/data/repositories/feedback_guidelines_repository.dart';

@immutable
class FeedbackGuidelinesState {
  const FeedbackGuidelinesState({
    this.titles = const [],
    this.loading = true,
    this.error,
  });

  final List<String> titles;
  final bool loading;

  /// Why the guidelines could not be loaded; the form offers a retry.
  final String? error;

  bool get failed => error != null;
}

/// The institute's feedback guidelines for a feedback form. They only help the
/// teacher, so a failure never blocks sending.
class FeedbackGuidelinesCubit extends SafeCubit<FeedbackGuidelinesState> {
  FeedbackGuidelinesCubit(this._repository)
    : super(const FeedbackGuidelinesState());

  final FeedbackGuidelinesRepository _repository;

  Future<void> load({bool refresh = false}) async {
    emit(const FeedbackGuidelinesState());
    try {
      final titles = await _repository.getTitles(refresh: refresh);
      emit(FeedbackGuidelinesState(titles: titles, loading: false));
    } on Object catch (e, st) {
      emit(FeedbackGuidelinesState(loading: false, error: errorMessage(e, st)));
    }
  }
}
