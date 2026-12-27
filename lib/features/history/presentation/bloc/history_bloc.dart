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
    this.logs = const [],
    this.searchQuery = '',
    this.moduleFilter = '',
    this.errorMessage,
  });

  final bool loading;
  final List<UserHistoryLog> logs;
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
    List<UserHistoryLog>? logs,
    String? searchQuery,
    String? moduleFilter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      loading: loading ?? this.loading,
      logs: logs ?? this.logs,
      searchQuery: searchQuery ?? this.searchQuery,
      moduleFilter: moduleFilter ?? this.moduleFilter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props =>
      [loading, logs, searchQuery, moduleFilter, errorMessage];
}

class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  HistoryBloc(this._repository) : super(const HistoryState()) {
    on<HistoryLoaded>(_onLoaded);
    on<HistorySearchChanged>(_onSearchChanged);
    on<HistoryModuleChanged>(_onModuleChanged);
  }

  final HistoryRepository _repository;

  Future<void> _onLoaded(
    HistoryLoaded event,
    Emitter<HistoryState> emit,
  ) async {
    emit(state.copyWith(loading: true, clearError: true));
    final res = await _repository.getHistory();
    res.fold(
      onFailure: (f) =>
          emit(state.copyWith(loading: false, errorMessage: f.message)),
      onSuccess: (logs) =>
          emit(state.copyWith(loading: false, logs: logs, clearError: true)),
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
