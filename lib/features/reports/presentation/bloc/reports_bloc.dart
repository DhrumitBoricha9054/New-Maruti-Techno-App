import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';

sealed class ReportsEvent extends Equatable {
  const ReportsEvent();

  @override
  List<Object?> get props => const [];
}

final class ReportsLoaded extends ReportsEvent {
  const ReportsLoaded();
}

final class ReportTypeChanged extends ReportsEvent {
  const ReportTypeChanged(this.type);
  final ReportType type;

  @override
  List<Object?> get props => [type];
}

final class ReportFiltersUpdated extends ReportsEvent {
  const ReportFiltersUpdated({
    this.from,
    this.to,
    this.month,
    this.customerId,
    this.supplierId,
    this.search,
    this.mode,
  });

  final String? from;
  final String? to;
  final String? month;
  final int? customerId;
  final int? supplierId;
  final String? search;
  final String? mode;

  @override
  List<Object?> get props =>
      [from, to, month, customerId, supplierId, search, mode];
}

class ReportsState extends Equatable {
  const ReportsState({
    this.loading = false,
    this.type = ReportType.monthly,
    this.from = '',
    this.to = '',
    this.month = '',
    this.customerId,
    this.supplierId,
    this.search = '',
    this.mode = 'both',
    this.payload = const ReportPayload(),
    this.errorMessage,
  });

  final bool loading;
  final ReportType type;
  final String from;
  final String to;
  final String month;
  final int? customerId;
  final int? supplierId;
  final String search;
  final String mode;
  final ReportPayload payload;
  final String? errorMessage;

  ReportsState copyWith({
    bool? loading,
    ReportType? type,
    String? from,
    String? to,
    String? month,
    int? customerId,
    bool clearCustomer = false,
    int? supplierId,
    bool clearSupplier = false,
    String? search,
    String? mode,
    ReportPayload? payload,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReportsState(
      loading: loading ?? this.loading,
      type: type ?? this.type,
      from: from ?? this.from,
      to: to ?? this.to,
      month: month ?? this.month,
      customerId: clearCustomer ? null : (customerId ?? this.customerId),
      supplierId: clearSupplier ? null : (supplierId ?? this.supplierId),
      search: search ?? this.search,
      mode: mode ?? this.mode,
      payload: payload ?? this.payload,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        loading,
        type,
        from,
        to,
        month,
        customerId,
        supplierId,
        search,
        mode,
        payload,
        errorMessage,
      ];
}

class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  ReportsBloc(this._repository) : super(ReportsState(month: _currentMonth())) {
    on<ReportsLoaded>(_onLoaded);
    on<ReportTypeChanged>(_onTypeChanged);
    on<ReportFiltersUpdated>(_onFiltersUpdated);
  }

  final ReportsRepository _repository;

  static String _currentMonth() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
  }

  Future<void> _onLoaded(
    ReportsLoaded event,
    Emitter<ReportsState> emit,
  ) async {
    emit(state.copyWith(loading: true, clearError: true));
    final res = await _repository.fetchReport(
      type: state.type,
      from: state.from,
      to: state.to,
      month: state.month,
      customerId: state.customerId,
      supplierId: state.supplierId,
      search: state.search,
      mode: state.type == ReportType.matrix ? state.mode : null,
    );
    res.fold(
      onFailure: (f) =>
          emit(state.copyWith(loading: false, errorMessage: f.message)),
      onSuccess: (data) =>
          emit(state.copyWith(loading: false, payload: data, clearError: true)),
    );
  }

  void _onTypeChanged(ReportTypeChanged event, Emitter<ReportsState> emit) {
    emit(state.copyWith(type: event.type));
    add(const ReportsLoaded());
  }

  void _onFiltersUpdated(
    ReportFiltersUpdated event,
    Emitter<ReportsState> emit,
  ) {
    emit(
      state.copyWith(
        from: event.from ?? state.from,
        to: event.to ?? state.to,
        month: event.month ?? state.month,
        customerId: event.customerId,
        clearCustomer: event.customerId == null,
        supplierId: event.supplierId,
        clearSupplier: event.supplierId == null,
        search: event.search ?? state.search,
        mode: event.mode ?? state.mode,
      ),
    );
    add(const ReportsLoaded());
  }
}
