import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:skoolzstar/core/bloc/safe_cubit.dart';
import 'package:skoolzstar/core/network/error_message.dart';
import 'package:skoolzstar/data/models/missing_feedback.dart';
import 'package:skoolzstar/data/repositories/missing_feedback_repository.dart';

enum MissingFeedbackStatus { loading, loaded, error }

class MissingFeedbackState extends Equatable {
  const MissingFeedbackState({
    required this.range,
    this.search = '',
    this.status = MissingFeedbackStatus.loading,
    this.items = const [],
    this.total = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.error = '',
  });

  final DayRange range;
  final String search;
  final MissingFeedbackStatus status;
  final List<MissingFeedback> items;

  /// Server-side total for the current filters.
  final int total;
  final bool hasMore;
  final bool loadingMore;
  final bool loadMoreFailed;
  final String error;

  MissingFeedbackState copyWith({
    DayRange? range,
    String? search,
    MissingFeedbackStatus? status,
    List<MissingFeedback>? items,
    int? total,
    bool? hasMore,
    bool? loadingMore,
    bool? loadMoreFailed,
    String? error,
  }) => MissingFeedbackState(
    range: range ?? this.range,
    search: search ?? this.search,
    status: status ?? this.status,
    items: items ?? this.items,
    total: total ?? this.total,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    error: error ?? this.error,
  );

  @override
  List<Object?> get props => [
    range,
    search,
    status,
    items,
    total,
    hasMore,
    loadingMore,
    loadMoreFailed,
    error,
  ];
}

class MissingFeedbackCubit extends SafeCubit<MissingFeedbackState> {
  MissingFeedbackCubit(
    this._repo, {
    this.debounce = const Duration(milliseconds: 400),
  }) : super(MissingFeedbackState(range: missingFeedbackDefaultRange()));

  static const pageSize = 25;

  final MissingFeedbackRepository _repo;

  /// Wait after the last keystroke before searching.
  final Duration debounce;
  Timer? _debounce;

  /// Bumped by every reload so answers for older filters are dropped.
  int _generation = 0;

  /// Rows answered on this screen: a request that was already running may
  /// still return them.
  final Set<String> _sent = {};

  Future<void> load() async {
    emit(
      state.copyWith(
        status: MissingFeedbackStatus.loading,
        items: const [],
        total: 0,
        hasMore: false,
      ),
    );
    final error = await _reload();
    if (error != null) {
      emit(state.copyWith(status: MissingFeedbackStatus.error, error: error));
    }
  }

  /// Pull-to-refresh: keeps the rows on screen. Returns an error or `null`.
  Future<String?> refresh() => _reload();

  void setSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(debounce, () {
      if (isClosed || value.trim() == state.search) return;
      emit(state.copyWith(search: value.trim()));
      unawaited(load());
    });
  }

  Future<void> setRange(DayRange range) async {
    if (range == state.range) return;
    emit(state.copyWith(range: range));
    await load();
  }

  Future<String?> _reload() async {
    final generation = ++_generation;
    emit(state.copyWith(loadingMore: false, loadMoreFailed: false));
    try {
      final page = await _fetch(1);
      if (generation != _generation) return null;
      emit(
        state.copyWith(
          status: MissingFeedbackStatus.loaded,
          items: _newRows(page, const []),
          total: page.totalCount,
          hasMore: page.hasNextPage,
        ),
      );
      return null;
    } on Object catch (e, st) {
      return generation == _generation ? errorMessage(e, st) : null;
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore) return;
    final generation = _generation;
    emit(state.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      // Answered rows leave the server's list too and shift its pages, so the
      // next page follows from the rows still held, not from a page counter.
      var number = state.items.length ~/ pageSize + 1;
      while (true) {
        final page = await _fetch(number);
        if (isClosed || generation != _generation) return;
        final added = _newRows(page, state.items);
        if (added.isEmpty && page.hasNextPage) {
          number++;
          continue;
        }
        emit(
          state.copyWith(
            items: [...state.items, ...added],
            total: page.totalCount,
            hasMore: page.hasNextPage,
            loadingMore: false,
          ),
        );
        return;
      }
    } on Object {
      if (generation != _generation) return;
      emit(state.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }

  Future<MissingFeedbackPage> _fetch(int page) => _repo.getPage(
    range: state.range,
    search: state.search,
    page: page,
    pageSize: pageSize,
  );

  List<MissingFeedback> _newRows(
    MissingFeedbackPage page,
    List<MissingFeedback> held,
  ) {
    final seen = {..._sent, for (final i in held) i.key};
    return [
      for (final i in page.items)
        if (seen.add(i.key)) i,
    ];
  }

  /// Sends feedback and takes the student off the list. Returns an error
  /// message, or `null` when it was sent.
  Future<String?> send(
    MissingFeedback item, {
    required String message,
    required bool isPositive,
  }) async {
    try {
      await _repo.send(item, message: message, isPositive: isPositive);
    } on Object catch (e, st) {
      return errorMessage(e, st);
    }
    _sent.add(item.key);
    final left = state.items.where((i) => i.key != item.key).toList();
    if (left.length != state.items.length) {
      emit(state.copyWith(items: left, total: state.total - 1));
    }
    return null;
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
