import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';

enum CatalogFilter { all, drivers, tracks, lowStock }

sealed class CatalogEvent extends Equatable {
  const CatalogEvent();

  @override
  List<Object?> get props => const [];
}

final class CatalogItemsLoaded extends CatalogEvent {
  const CatalogItemsLoaded();
}

final class CatalogSearchChanged extends CatalogEvent {
  const CatalogSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class CatalogFilterChanged extends CatalogEvent {
  const CatalogFilterChanged(this.filter);
  final CatalogFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class CatalogItemRestocked extends CatalogEvent {
  const CatalogItemRestocked({
    required this.sku,
    required this.addedUnits,
  });

  final String sku;
  final int addedUnits;

  @override
  List<Object?> get props => [sku, addedUnits];
}

final class CatalogItemAdded extends CatalogEvent {
  const CatalogItemAdded({
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.reorderAt,
    required this.binLocation,
  });

  final String sku;
  final String name;
  final ItemCategory category;
  final int quantity;
  final int reorderAt;
  final String binLocation;

  @override
  List<Object?> get props => [sku, name, category, quantity, reorderAt, binLocation];
}

enum CatalogLoadStatus { initial, loading, loaded, failure }

class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogLoadStatus.initial,
    this.items = const [],
    this.filter = CatalogFilter.all,
    this.searchQuery = '',
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final CatalogLoadStatus status;
  final List<CatalogItem> items;
  final CatalogFilter filter;
  final String searchQuery;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  List<CatalogItem> get filteredItems {
    final q = searchQuery.trim().toLowerCase();
    return items.where((item) {
      final matchesFilter = switch (filter) {
        CatalogFilter.all => true,
        CatalogFilter.drivers => item.category == ItemCategory.drivers,
        CatalogFilter.tracks => item.category == ItemCategory.tracks,
        CatalogFilter.lowStock => item.health != StockHealth.healthy,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return item.sku.toLowerCase().contains(q) ||
          item.name.toLowerCase().contains(q) ||
          item.binLocation.toLowerCase().contains(q);
    }).toList();
  }

  CatalogState copyWith({
    CatalogLoadStatus? status,
    List<CatalogItem>? items,
    CatalogFilter? filter,
    String? searchQuery,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return CatalogState(
      status: status ?? this.status,
      items: items ?? this.items,
      filter: filter ?? this.filter,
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
        items,
        filter,
        searchQuery,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc({
    required this._getItems,
    required this._restockItem,
    required this._addItem,
    required this._soundService,
  }) : super(const CatalogState()) {
    on<CatalogItemsLoaded>(_onLoaded);
    on<CatalogSearchChanged>(_onSearchChanged);
    on<CatalogFilterChanged>(_onFilterChanged);
    on<CatalogItemRestocked>(_onRestocked);
    on<CatalogItemAdded>(_onItemAdded);
  }

  final GetCatalogItems _getItems;
  final RestockCatalogItem _restockItem;
  final AddCatalogItem _addItem;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    CatalogItemsLoaded event,
    Emitter<CatalogState> emit,
  ) async {
    if (state.items.isEmpty) {
      emit(state.copyWith(status: CatalogLoadStatus.loading, clearError: true));
    }
    final result = await _getItems(const NoParams());
    result.fold(
      onFailure: (failure) => emit(
        state.copyWith(
          status: CatalogLoadStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      onSuccess: (items) => emit(
        state.copyWith(
          status: CatalogLoadStatus.loaded,
          items: items,
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(CatalogSearchChanged event, Emitter<CatalogState> emit) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(CatalogFilterChanged event, Emitter<CatalogState> emit) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onRestocked(
    CatalogItemRestocked event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _restockItem(
      RestockItemParams(sku: event.sku, addedUnits: event.addedUnits),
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
      onSuccess: (updated) async {
        await _soundService.play(WarehouseSound.qcVerified);
        final next = state.items
            .map((i) => i.sku == updated.sku ? updated : i)
            .toList();
        emit(
          state.copyWith(
            items: next,
            bannerTitle: '${updated.sku} restocked (+${event.addedUnits})',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onItemAdded(
    CatalogItemAdded event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _addItem(
      AddCatalogItemParams(
        sku: event.sku,
        name: event.name,
        category: event.category,
        quantity: event.quantity,
        reorderAt: event.reorderAt,
        binLocation: event.binLocation,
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
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(
          state.copyWith(
            items: [created, ...state.items],
            bannerTitle: '${created.sku} added to ${created.binLocation}',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
