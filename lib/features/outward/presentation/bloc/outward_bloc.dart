import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';

enum OutwardModeFilter { all, pcs, kg, both }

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

final class OutwardModeFilterChanged extends OutwardEvent {
  const OutwardModeFilterChanged(this.filter);
  final OutwardModeFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class OutwardDatePartyFilterUpdated extends OutwardEvent {
  const OutwardDatePartyFilterUpdated({
    this.fromDate = '',
    this.toDate = '',
    this.customerId,
  });

  final String fromDate;
  final String toDate;
  final int? customerId;

  @override
  List<Object?> get props => [fromDate, toDate, customerId];
}

final class OutwardOrderCreated extends OutwardEvent {
  const OutwardOrderCreated({
    this.outwardNo,
    required this.entryDate,
    required this.customerId,
    this.note = '',
    required this.items,
  });

  final String? outwardNo;
  final String entryDate;
  final int customerId;
  final String note;
  final List<OutwardLineInput> items;

  @override
  List<Object?> get props => [outwardNo, entryDate, customerId, note, items];
}

final class OutwardOrderUpdated extends OutwardEvent {
  const OutwardOrderUpdated({
    required this.id,
    this.outwardNo,
    required this.entryDate,
    required this.customerId,
    this.note = '',
    required this.items,
  });

  final int id;
  final String? outwardNo;
  final String entryDate;
  final int customerId;
  final String note;
  final List<OutwardLineInput> items;

  @override
  List<Object?> get props => [id, outwardNo, entryDate, customerId, note, items];
}

final class OutwardOrderDeleted extends OutwardEvent {
  const OutwardOrderDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

enum OutwardLoadStatus { initial, loading, loaded, failure }

class OutwardState extends Equatable {
  const OutwardState({
    this.status = OutwardLoadStatus.initial,
    this.orders = const [],
    this.filter = OutwardModeFilter.all,
    this.searchQuery = '',
    this.fromDate = '',
    this.toDate = '',
    this.customerId,
    this.activeActionId,
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final OutwardLoadStatus status;
  final List<OutwardOrder> orders;
  final OutwardModeFilter filter;
  final String searchQuery;
  final String fromDate;
  final String toDate;
  final int? customerId;
  final int? activeActionId;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  bool get hasRemoteFilter =>
      fromDate.isNotEmpty || toDate.isNotEmpty || customerId != null;

  List<OutwardOrder> get filteredOrders {
    final q = searchQuery.trim().toLowerCase();
    return orders.where((o) {
      final matchesFilter = switch (filter) {
        OutwardModeFilter.all => true,
        OutwardModeFilter.pcs => o.items.any((l) => l.mode == StockMode.pcs),
        OutwardModeFilter.kg => o.items.any((l) => l.mode == StockMode.kg),
        OutwardModeFilter.both => o.items.any((l) => l.mode == StockMode.both),
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return o.outwardNo.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          o.note.toLowerCase().contains(q) ||
          o.items.any((l) => l.itemName.toLowerCase().contains(q));
    }).toList();
  }

  OutwardState copyWith({
    OutwardLoadStatus? status,
    List<OutwardOrder>? orders,
    OutwardModeFilter? filter,
    String? searchQuery,
    String? fromDate,
    String? toDate,
    int? customerId,
    bool clearCustomer = false,
    int? activeActionId,
    bool clearActiveAction = false,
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
      fromDate: fromDate ?? this.fromDate,
      toDate: toDate ?? this.toDate,
      customerId: clearCustomer ? null : (customerId ?? this.customerId),
      activeActionId:
          clearActiveAction ? null : (activeActionId ?? this.activeActionId),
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
        fromDate,
        toDate,
        customerId,
        activeActionId,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class OutwardBloc extends Bloc<OutwardEvent, OutwardState> {
  OutwardBloc({
    required this._getOrders,
    required this._createOrder,
    required this._updateOrder,
    required this._deleteOrder,
    required this._soundService,
  }) : super(const OutwardState()) {
    on<OutwardOrdersLoaded>(_onLoaded);
    on<OutwardSearchChanged>(_onSearchChanged);
    on<OutwardModeFilterChanged>(_onFilterChanged);
    on<OutwardDatePartyFilterUpdated>(_onDatePartyFilterUpdated);
    on<OutwardOrderCreated>(_onOrderCreated);
    on<OutwardOrderUpdated>(_onOrderUpdated);
    on<OutwardOrderDeleted>(_onOrderDeleted);
  }

  final GetOutwardOrders _getOrders;
  final CreateOutwardOrder _createOrder;
  final UpdateOutwardOrder _updateOrder;
  final DeleteOutwardOrder _deleteOrder;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    OutwardOrdersLoaded event,
    Emitter<OutwardState> emit,
  ) async {
    if (state.orders.isEmpty) {
      emit(state.copyWith(status: OutwardLoadStatus.loading, clearError: true));
    }
    final result = state.hasRemoteFilter
        ? await _getOrders.fetchFiltered(
            from: state.fromDate.isEmpty ? null : state.fromDate,
            to: state.toDate.isEmpty ? null : state.toDate,
            customerId: state.customerId,
          )
        : await _getOrders();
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

  void _onSearchChanged(
    OutwardSearchChanged event,
    Emitter<OutwardState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(
    OutwardModeFilterChanged event,
    Emitter<OutwardState> emit,
  ) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onDatePartyFilterUpdated(
    OutwardDatePartyFilterUpdated event,
    Emitter<OutwardState> emit,
  ) async {
    emit(
      state.copyWith(
        fromDate: event.fromDate,
        toDate: event.toDate,
        customerId: event.customerId,
        clearCustomer: event.customerId == null,
      ),
    );
    await _onLoaded(const OutwardOrdersLoaded(), emit);
  }

  Future<void> _onOrderCreated(
    OutwardOrderCreated event,
    Emitter<OutwardState> emit,
  ) async {
    final result = await _createOrder(
      OutwardEntryParams(
        outwardNo: event.outwardNo,
        entryDate: event.entryDate,
        customerId: event.customerId,
        note: event.note,
        items: event.items,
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
            bannerTitle: '${created.outwardNo} dispatched',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onOrderUpdated(
    OutwardOrderUpdated event,
    Emitter<OutwardState> emit,
  ) async {
    emit(state.copyWith(activeActionId: event.id));
    final result = await _updateOrder(
      OutwardEntryParams(
        id: event.id,
        outwardNo: event.outwardNo,
        entryDate: event.entryDate,
        customerId: event.customerId,
        note: event.note,
        items: event.items,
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
        await _soundService.play(WarehouseSound.dispatchOrder);
        final next = state.orders
            .map((o) => o.id == updated.id ? updated : o)
            .toList();
        emit(
          state.copyWith(
            clearActiveAction: true,
            orders: next,
            bannerTitle: '${updated.outwardNo} updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onOrderDeleted(
    OutwardOrderDeleted event,
    Emitter<OutwardState> emit,
  ) async {
    emit(state.copyWith(activeActionId: event.id));
    final result = await _deleteOrder(event.id);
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
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        final next = state.orders.where((o) => o.id != event.id).toList();
        emit(
          state.copyWith(
            clearActiveAction: true,
            orders: next,
            bannerTitle: 'Outward entry deleted & stock restored',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
