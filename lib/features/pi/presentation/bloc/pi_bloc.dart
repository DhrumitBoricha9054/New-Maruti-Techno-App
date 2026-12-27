import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';
import 'package:flutter_application_1/features/pi/domain/usecases/manage_purchase_orders.dart';

sealed class PiEvent extends Equatable {
  const PiEvent();

  @override
  List<Object?> get props => const [];
}

final class PiLoaded extends PiEvent {
  const PiLoaded();
}

final class PiSearchChanged extends PiEvent {
  const PiSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class PiDatePartyFilterUpdated extends PiEvent {
  const PiDatePartyFilterUpdated({
    this.fromDate = '',
    this.toDate = '',
    this.supplierId,
  });

  final String fromDate;
  final String toDate;
  final int? supplierId;

  @override
  List<Object?> get props => [fromDate, toDate, supplierId];
}

final class PiCreated extends PiEvent {
  const PiCreated({
    required this.challanNo,
    required this.entryDate,
    required this.supplierId,
    this.note = '',
    this.gstEnabled = false,
    this.gstPercent = 0.0,
    required this.items,
  });

  final String challanNo;
  final String entryDate;
  final int supplierId;
  final String note;
  final bool gstEnabled;
  final double gstPercent;
  final List<PurchaseLineInput> items;

  @override
  List<Object?> get props => [
        challanNo,
        entryDate,
        supplierId,
        note,
        gstEnabled,
        gstPercent,
        items,
      ];
}

final class PiUpdated extends PiEvent {
  const PiUpdated({
    required this.id,
    required this.challanNo,
    required this.entryDate,
    required this.supplierId,
    this.note = '',
    this.gstEnabled = false,
    this.gstPercent = 0.0,
    required this.items,
  });

  final int id;
  final String challanNo;
  final String entryDate;
  final int supplierId;
  final String note;
  final bool gstEnabled;
  final double gstPercent;
  final List<PurchaseLineInput> items;

  @override
  List<Object?> get props => [
        id,
        challanNo,
        entryDate,
        supplierId,
        note,
        gstEnabled,
        gstPercent,
        items,
      ];
}

final class PiDeleted extends PiEvent {
  const PiDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

enum PiLoadStatus { initial, loading, loaded, failure }

class PiState extends Equatable {
  const PiState({
    this.status = PiLoadStatus.initial,
    this.orders = const [],
    this.searchQuery = '',
    this.fromDate = '',
    this.toDate = '',
    this.supplierId,
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final PiLoadStatus status;
  final List<PurchaseOrder> orders;
  final String searchQuery;
  final String fromDate;
  final String toDate;
  final int? supplierId;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  bool get hasRemoteFilter =>
      fromDate.isNotEmpty || toDate.isNotEmpty || supplierId != null;

  List<PurchaseOrder> get filteredOrders {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return orders;
    return orders.where((o) {
      return o.challanNo.toLowerCase().contains(q) ||
          o.supplierName.toLowerCase().contains(q) ||
          o.note.toLowerCase().contains(q) ||
          o.items.any((l) => l.itemName.toLowerCase().contains(q));
    }).toList();
  }

  PiState copyWith({
    PiLoadStatus? status,
    List<PurchaseOrder>? orders,
    String? searchQuery,
    String? fromDate,
    String? toDate,
    int? supplierId,
    bool clearSupplier = false,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return PiState(
      status: status ?? this.status,
      orders: orders ?? this.orders,
      searchQuery: searchQuery ?? this.searchQuery,
      fromDate: fromDate ?? this.fromDate,
      toDate: toDate ?? this.toDate,
      supplierId: clearSupplier ? null : (supplierId ?? this.supplierId),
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
        searchQuery,
        fromDate,
        toDate,
        supplierId,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class PiBloc extends Bloc<PiEvent, PiState> {
  PiBloc({
    required this._getPurchases,
    required this._createPurchase,
    required this._updatePurchase,
    required this._deletePurchase,
    required this._soundService,
  }) : super(const PiState()) {
    on<PiLoaded>(_onLoaded);
    on<PiSearchChanged>(_onSearchChanged);
    on<PiDatePartyFilterUpdated>(_onDatePartyFilterUpdated);
    on<PiCreated>(_onCreated);
    on<PiUpdated>(_onUpdated);
    on<PiDeleted>(_onDeleted);
  }

  final GetPurchaseOrders _getPurchases;
  final CreatePurchaseOrder _createPurchase;
  final UpdatePurchaseOrder _updatePurchase;
  final DeletePurchaseOrder _deletePurchase;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(PiLoaded event, Emitter<PiState> emit) async {
    if (state.orders.isEmpty) {
      emit(state.copyWith(status: PiLoadStatus.loading, clearError: true));
    }
    final res = state.hasRemoteFilter
        ? await _getPurchases.fetchFiltered(
            from: state.fromDate.isEmpty ? null : state.fromDate,
            to: state.toDate.isEmpty ? null : state.toDate,
            supplierId: state.supplierId,
          )
        : await _getPurchases();
    res.fold(
      onFailure: (f) => emit(
        state.copyWith(status: PiLoadStatus.failure, errorMessage: f.message),
      ),
      onSuccess: (orders) => emit(
        state.copyWith(
          status: PiLoadStatus.loaded,
          orders: orders,
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(PiSearchChanged event, Emitter<PiState> emit) {
    emit(state.copyWith(searchQuery: event.query));
  }

  Future<void> _onDatePartyFilterUpdated(
    PiDatePartyFilterUpdated event,
    Emitter<PiState> emit,
  ) async {
    emit(
      state.copyWith(
        fromDate: event.fromDate,
        toDate: event.toDate,
        supplierId: event.supplierId,
        clearSupplier: event.supplierId == null,
      ),
    );
    await _onLoaded(const PiLoaded(), emit);
  }

  Future<void> _onCreated(PiCreated event, Emitter<PiState> emit) async {
    final res = await _createPurchase(
      PurchaseOrderParams(
        challanNo: event.challanNo,
        entryDate: event.entryDate,
        supplierId: event.supplierId,
        note: event.note,
        gstEnabled: event.gstEnabled,
        gstPercent: event.gstPercent,
        items: event.items,
      ),
    );
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(
          state.copyWith(
            errorMessage: f.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
      onSuccess: (created) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(
          state.copyWith(
            orders: [created, ...state.orders],
            bannerTitle: '${created.challanNo} saved',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onUpdated(PiUpdated event, Emitter<PiState> emit) async {
    final res = await _updatePurchase(
      PurchaseOrderParams(
        id: event.id,
        challanNo: event.challanNo,
        entryDate: event.entryDate,
        supplierId: event.supplierId,
        note: event.note,
        gstEnabled: event.gstEnabled,
        gstPercent: event.gstPercent,
        items: event.items,
      ),
    );
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(
          state.copyWith(
            errorMessage: f.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
      onSuccess: (updated) async {
        await _soundService.play(WarehouseSound.qcVerified);
        final next =
            state.orders.map((o) => o.id == updated.id ? updated : o).toList();
        emit(
          state.copyWith(
            orders: next,
            bannerTitle: '${updated.challanNo} updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onDeleted(PiDeleted event, Emitter<PiState> emit) async {
    final res = await _deletePurchase(event.id);
    await res.fold(
      onFailure: (f) async {
        await _soundService.play(WarehouseSound.error);
        emit(
          state.copyWith(
            errorMessage: f.message,
            errorTick: state.errorTick + 1,
          ),
        );
      },
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        final next = state.orders.where((o) => o.id != event.id).toList();
        emit(
          state.copyWith(
            orders: next,
            bannerTitle: 'Purchase entry deleted',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
