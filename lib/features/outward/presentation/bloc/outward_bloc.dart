import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';

enum OutwardFilter { all, packing, inTransit }

sealed class OutwardEvent extends Equatable {
  const OutwardEvent();

  @override
  List<Object?> get props => const [];
}

final class OutwardOrdersLoaded extends OutwardEvent {
  const OutwardOrdersLoaded();
}

final class OutwardSearchChanged extends OutwardEvent {
  const OutwardSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class OutwardFilterChanged extends OutwardEvent {
  const OutwardFilterChanged(this.filter);
  final OutwardFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class OutwardOrderStatusUpdated extends OutwardEvent {
  const OutwardOrderStatusUpdated({
    required this.orderId,
    required this.nextStatus,
  });

  final String orderId;
  final OutwardStatus nextStatus;

  @override
  List<Object?> get props => [orderId, nextStatus];
}

final class OutwardOrderCreated extends OutwardEvent {
  const OutwardOrderCreated({
    required this.clientName,
    required this.carrier,
    required this.destination,
    required this.units,
  });

  final String clientName;
  final String carrier;
  final String destination;
  final int units;

  @override
  List<Object?> get props => [clientName, carrier, destination, units];
}

enum OutwardLoadStatus { initial, loading, loaded, failure }

class OutwardState extends Equatable {
  const OutwardState({
    this.status = OutwardLoadStatus.initial,
    this.orders = const [],
    this.filter = OutwardFilter.all,
    this.searchQuery = '',
    this.activeActionId,
    this.lastUpdatedOrderId,
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final OutwardLoadStatus status;
  final List<OutwardOrder> orders;
  final OutwardFilter filter;
  final String searchQuery;
  final String? activeActionId;
  final String? lastUpdatedOrderId;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  List<OutwardOrder> get filteredOrders {
    final q = searchQuery.trim().toLowerCase();
    return orders.where((o) {
      final matchesFilter = switch (filter) {
        OutwardFilter.all => true,
        OutwardFilter.packing => o.status == OutwardStatus.packing,
        OutwardFilter.inTransit => o.status == OutwardStatus.inTransit,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return o.id.toLowerCase().contains(q) ||
          o.clientName.toLowerCase().contains(q) ||
          o.destination.toLowerCase().contains(q) ||
          o.carrier.toLowerCase().contains(q);
    }).toList();
  }

  int get packingCount =>
      orders.where((o) => o.status == OutwardStatus.packing).length;

  int get inTransitCount =>
      orders.where((o) => o.status == OutwardStatus.inTransit).length;

  OutwardState copyWith({
    OutwardLoadStatus? status,
    List<OutwardOrder>? orders,
    OutwardFilter? filter,
    String? searchQuery,
    String? activeActionId,
    bool clearActiveAction = false,
    String? lastUpdatedOrderId,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return OutwardState(
      status: status ?? this.status,
      orders: orders ?? this.orders,
      filter: filter ?? this.filter,
      searchQuery: searchQuery ?? this.searchQuery,
      activeActionId: clearActiveAction ? null : (activeActionId ?? this.activeActionId),
      lastUpdatedOrderId: lastUpdatedOrderId ?? this.lastUpdatedOrderId,
      bannerTitle: bannerTitle ?? this.bannerTitle,
      bannerTick: bannerTick ?? this.bannerTick,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorTick: errorTick ?? this.errorTick,
    );
  }

  @override
  List<Object?> get props => [
        status,
        orders,
        filter,
        searchQuery,
        activeActionId,
        lastUpdatedOrderId,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class OutwardBloc extends Bloc<OutwardEvent, OutwardState> {
  OutwardBloc({
    required this._getOrders,
    required this._updateStatus,
    required this._createOrder,
    required this._soundService,
  }) : super(const OutwardState()) {
    on<OutwardOrdersLoaded>(_onLoaded);
    on<OutwardSearchChanged>(_onSearchChanged);
    on<OutwardFilterChanged>(_onFilterChanged);
    on<OutwardOrderStatusUpdated>(_onStatusUpdated);
    on<OutwardOrderCreated>(_onOrderCreated);
  }

  final GetOutwardOrders _getOrders;
  final UpdateOutwardOrderStatus _updateStatus;
  final CreateOutwardOrder _createOrder;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    OutwardOrdersLoaded event,
    Emitter<OutwardState> emit,
  ) async {
    if (state.orders.isEmpty) {
      emit(state.copyWith(status: OutwardLoadStatus.loading, clearError: true));
    }
    final result = await _getOrders(const NoParams());
    result.fold(
      onFailure: (failure) => emit(
        state.copyWith(
          status: OutwardLoadStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      onSuccess: (orders) => emit(
        state.copyWith(
          status: OutwardLoadStatus.loaded,
          orders: orders,
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(OutwardSearchChanged event, Emitter<OutwardState> emit) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(OutwardFilterChanged event, Emitter<OutwardState> emit) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onStatusUpdated(
    OutwardOrderStatusUpdated event,
    Emitter<OutwardState> emit,
  ) async {
    emit(state.copyWith(activeActionId: event.orderId));
    final result = await _updateStatus(
      UpdateOutwardStatusParams(
        orderId: event.orderId,
        status: event.nextStatus,
      ),
    );
    await result.fold(
      onFailure: (failure) async {
        await _soundService.play(WarehouseSound.error);
        emit(
          state.copyWith(
            clearActiveAction: true,
            errorMessage: failure.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
      onSuccess: (updated) async {
        final sound = updated.status == OutwardStatus.inTransit
            ? WarehouseSound.dispatchOrder
            : WarehouseSound.statusUpdated;
        await _soundService.play(sound);

        final nextOrders = state.orders
            .map((o) => o.id == updated.id ? updated : o)
            .toList();
        final bannerText = switch (updated.status) {
          OutwardStatus.packing => '${updated.id} moved to packing',
          OutwardStatus.inTransit => '${updated.id} marked ready',
          OutwardStatus.delivered => '${updated.id} marked delivered',
        };
        emit(
          state.copyWith(
            clearActiveAction: true,
            orders: nextOrders,
            lastUpdatedOrderId: updated.id,
            bannerTitle: bannerText,
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onOrderCreated(
    OutwardOrderCreated event,
    Emitter<OutwardState> emit,
  ) async {
    final result = await _createOrder(
      CreateOutwardOrderParams(
        clientName: event.clientName,
        carrier: event.carrier,
        destination: event.destination,
        units: event.units,
      ),
    );
    await result.fold(
      onFailure: (failure) async {
        await _soundService.play(WarehouseSound.error);
        emit(
          state.copyWith(
            errorMessage: failure.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
      onSuccess: (created) async {
        await _soundService.play(WarehouseSound.dispatchOrder);
        emit(
          state.copyWith(
            orders: [created, ...state.orders],
            lastUpdatedOrderId: created.id,
            bannerTitle: '${created.id} dispatch queued',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
