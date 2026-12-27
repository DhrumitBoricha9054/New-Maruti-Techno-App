import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';
import 'package:flutter_application_1/features/inventory/domain/usecases/manage_inventory.dart';

sealed class InventoryEvent extends Equatable {
  const InventoryEvent();

  @override
  List<Object?> get props => const [];
}

final class InventoryLoaded extends InventoryEvent {
  const InventoryLoaded();
}

final class InventoryTypeChanged extends InventoryEvent {
  const InventoryTypeChanged(this.type);
  final ItemType type;

  @override
  List<Object?> get props => [type];
}

final class InventorySearchChanged extends InventoryEvent {
  const InventorySearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class InventoryAdjusted extends InventoryEvent {
  const InventoryAdjusted({
    required this.itemId,
    required this.direction,
    required this.qty,
    this.note = '',
  });

  final int itemId;
  final String direction;
  final double qty;
  final String note;

  @override
  List<Object?> get props => [itemId, direction, qty, note];
}

enum InventoryLoadStatus { initial, loading, loaded, failure }

class InventoryState extends Equatable {
  const InventoryState({
    this.status = InventoryLoadStatus.initial,
    this.type = ItemType.supplier,
    this.items = const [],
    this.searchQuery = '',
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final InventoryLoadStatus status;
  final ItemType type;
  final List<InventoryStockItem> items;
  final String searchQuery;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  List<InventoryStockItem> get filteredItems {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items
        .where((i) =>
            i.name.toLowerCase().contains(q) ||
            i.unitFormat.toLowerCase().contains(q))
        .toList();
  }

  InventoryState copyWith({
    InventoryLoadStatus? status,
    ItemType? type,
    List<InventoryStockItem>? items,
    String? searchQuery,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return InventoryState(
      status: status ?? this.status,
      type: type ?? this.type,
      items: items ?? this.items,
      searchQuery: searchQuery ?? this.searchQuery,
      bannerTitle: bannerTitle ?? this.bannerTitle,
      bannerTick: bannerTick ?? this.bannerTick,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorTick: errorTick ?? this.errorTick,
    );
  }

  @override
  List<Object?> get props => [
        status,
        type,
        items,
        searchQuery,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class InventoryBloc extends Bloc<InventoryEvent, InventoryState> {
  InventoryBloc({
    required this._getStock,
    required this._adjustStock,
    required this._soundService,
  }) : super(const InventoryState()) {
    on<InventoryLoaded>(_onLoaded);
    on<InventoryTypeChanged>(_onTypeChanged);
    on<InventorySearchChanged>(_onSearchChanged);
    on<InventoryAdjusted>(_onAdjusted);
  }

  final GetInventoryStock _getStock;
  final AdjustInventoryStock _adjustStock;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    InventoryLoaded event,
    Emitter<InventoryState> emit,
  ) async {
    if (state.items.isEmpty) {
      emit(state.copyWith(status: InventoryLoadStatus.loading, clearError: true));
    }
    final res = await _getStock(GetInventoryStockParams(type: state.type));
    res.fold(
      onFailure: (f) => emit(
        state.copyWith(
          status: InventoryLoadStatus.failure,
          errorMessage: f.message,
        ),
      ),
      onSuccess: (items) => emit(
        state.copyWith(
          status: InventoryLoadStatus.loaded,
          items: items,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onTypeChanged(
    InventoryTypeChanged event,
    Emitter<InventoryState> emit,
  ) async {
    emit(
      state.copyWith(
        type: event.type,
        status: InventoryLoadStatus.loading,
        items: const [],
        clearError: true,
      ),
    );
    add(const InventoryLoaded());
  }

  void _onSearchChanged(
    InventorySearchChanged event,
    Emitter<InventoryState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  Future<void> _onAdjusted(
    InventoryAdjusted event,
    Emitter<InventoryState> emit,
  ) async {
    final res = await _adjustStock(
      AdjustInventoryParams(
        itemId: event.itemId,
        direction: event.direction,
        qty: event.qty,
        note: event.note,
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
        await _soundService.play(WarehouseSound.statusUpdated);
        final next = state.items
            .map((e) => e.id == updated.id ? updated : e)
            .toList();
        emit(
          state.copyWith(
            items: next,
            bannerTitle: '${updated.name} stock updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
