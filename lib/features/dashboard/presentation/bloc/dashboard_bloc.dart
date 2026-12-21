import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/usecases/get_dashboard_summary.dart';

sealed class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => const [];
}

final class DashboardLoaded extends DashboardEvent {
  const DashboardLoaded();
}

enum DashboardStatus { initial, loading, loaded, failure }

class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.summary,
    this.errorMessage,
  });

  final DashboardStatus status;
  final DashboardSummary? summary;
  final String? errorMessage;

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardSummary? summary,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, summary, errorMessage];
}

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({required this._getDashboardSummary})
      : super(const DashboardState()) {
    on<DashboardLoaded>(_onLoaded);
  }

  final GetDashboardSummary _getDashboardSummary;

  Future<void> _onLoaded(
    DashboardLoaded event,
    Emitter<DashboardState> emit,
  ) async {
    if (state.summary == null) {
      emit(state.copyWith(status: DashboardStatus.loading, clearError: true));
    }
    final result = await _getDashboardSummary(const NoParams());
    result.fold(
      onFailure: (failure) => emit(
        state.copyWith(
          status: DashboardStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      onSuccess: (summary) => emit(
        state.copyWith(
          status: DashboardStatus.loaded,
          summary: summary,
          clearError: true,
        ),
      ),
    );
  }
}
