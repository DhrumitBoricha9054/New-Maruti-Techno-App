import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/features/history/data/history_repository.dart';

sealed class HistoryEvent extends Equatable {
  const HistoryEvent();

  @override
  List<Object?> get props => const [];
}

final class HistoryLoaded extends HistoryEvent {
  const HistoryLoaded();
}

final class HistoryLoadMoreRequested extends HistoryEvent {
  const HistoryLoadMoreRequested();
}

final class HistorySearchChanged extends HistoryEvent {
  const HistorySearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class HistoryModuleChanged extends HistoryEvent {
  const HistoryModuleChanged(this.module);
  final String module;

  @override
  List<Object?> get props => [module];
}

class HistoryState extends Equatable {
  const HistoryState({
    this.loading = false,
    this.loadingMore = false,
    this.logs = const [],
    this.total = 0,
    this.hasMore = false,
    this.searchQuery = '',
    this.moduleFilter = '',
    this.errorMessage,
  });

  final bool loading;
  final bool loadingMore;
  final List<UserHistoryLog> logs;
  final int total;
  final bool hasMore;
  final String searchQuery;
  final String moduleFilter;
  final String? errorMessage;

  List<UserHistoryLog> get filteredLogs {
    final q = searchQuery.trim().toLowerCase();
    return logs.where((log) {
      if (moduleFilter.isNotEmpty &&
          log.module.toLowerCase() != moduleFilter.toLowerCase()) {
        return false;
      }
      if (q.isEmpty) return true;
      return log.username.toLowerCase().contains(q) ||
          log.fullName.toLowerCase().contains(q) ||
          log.module.toLowerCase().contains(q) ||
          log.action.toLowerCase().contains(q) ||
          log.refLabel.toLowerCase().contains(q) ||
          log.changesSummary.toLowerCase().contains(q);
    }).toList();
  }

  HistoryState copyWith({
    bool? loading,
    bool? loadingMore,
    List<UserHistoryLog>? logs,
    int? total,
    bool? hasMore,
    String? searchQuery,
    String? moduleFilter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      logs: logs ?? this.logs,
      total: total ?? this.total,
      hasMore: hasMore ?? this.hasMore,
      searchQuery: searchQuery ?? this.searchQuery,
      moduleFilter: moduleFilter ?? this.moduleFilter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        loading,
        loadingMore,
        logs,
        total,
        hasMore,
        searchQuery,
        moduleFilter,
        errorMessage,
      ];
}

class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  HistoryBloc(this._repository) : super(const HistoryState()) {
    on<HistoryLoaded>(_onLoaded);
    on<HistoryLoadMoreRequested>(_onLoadMore);
    on<HistorySearchChanged>(_onSearchChanged);
    on<HistoryModuleChanged>(_onModuleChanged);
  }

  static const int _pageSize = 200;
  final HistoryRepository _repository;

  Future<void> _onLoaded(
    HistoryLoaded event,
    Emitter<HistoryState> emit,
  ) async {
    emit(state.copyWith(loading: true, clearError: true));
    final res = await _repository.getHistoryPage(
      limit: _pageSize,
      offset: 0,
    );
    res.fold(
      onFailure: (f) =>
          emit(state.copyWith(loading: false, errorMessage: f.message)),
      onSuccess: (page) => emit(
        state.copyWith(
          loading: false,
          logs: page.logs,
          total: page.total,
          hasMore: page.hasMore,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onLoadMore(
    HistoryLoadMoreRequested event,
    Emitter<HistoryState> emit,
  ) async {
    if (state.loadingMore || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true, clearError: true));
    final res = await _repository.getHistoryPage(
      limit: _pageSize,
      offset: state.logs.length,
    );
    res.fold(
      onFailure: (f) =>
          emit(state.copyWith(loadingMore: false, errorMessage: f.message)),
      onSuccess: (page) => emit(
        state.copyWith(
          loadingMore: false,
          logs: [...state.logs, ...page.logs],
          total: page.total,
          hasMore: page.hasMore,
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(
    HistorySearchChanged event,
    Emitter<HistoryState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onModuleChanged(
    HistoryModuleChanged event,
    Emitter<HistoryState> emit,
  ) {
    emit(state.copyWith(moduleFilter: event.module));
  }
}
