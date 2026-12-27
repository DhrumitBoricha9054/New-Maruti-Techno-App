import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';

enum CatalogFilter { all, customer, supplier }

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

final class CatalogItemCreated extends CatalogEvent {
  const CatalogItemCreated({
    required this.name,
    this.itemType = ItemType.customer,
    this.weight = 0.0,
    this.description = '',
    this.process = '',
    this.surfaceArea = '',
    this.micron = '',
    this.unitFormat = 'PCS',
  });

  final String name;
  final ItemType itemType;
  final double weight;
  final String description;
  final String process;
  final String surfaceArea;
  final String micron;
  final String unitFormat;

  @override
  List<Object?> get props => [
        name,
        itemType,
        weight,
        description,
        process,
        surfaceArea,
        micron,
        unitFormat,
      ];
}

final class CatalogItemUpdated extends CatalogEvent {
  const CatalogItemUpdated({
    required this.id,
    required this.name,
    this.itemType = ItemType.customer,
    this.weight = 0.0,
    this.description = '',
    this.process = '',
    this.surfaceArea = '',
    this.micron = '',
    this.unitFormat = 'PCS',
  });

  final int id;
  final String name;
  final ItemType itemType;
  final double weight;
  final String description;
  final String process;
  final String surfaceArea;
  final String micron;
  final String unitFormat;

  @override
  List<Object?> get props => [
        id,
        name,
        itemType,
        weight,
        description,
        process,
        surfaceArea,
        micron,
        unitFormat,
      ];
}

final class CatalogItemDeleted extends CatalogEvent {
  const CatalogItemDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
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
        CatalogFilter.customer => item.itemType == ItemType.customer,
        CatalogFilter.supplier => item.itemType == ItemType.supplier,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          item.process.toLowerCase().contains(q) ||
          item.unitFormat.toLowerCase().contains(q) ||
          item.id.toString().contains(q);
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
    required this._createItem,
    required this._updateItem,
    required this._deleteItem,
    required this._soundService,
  }) : super(const CatalogState()) {
    on<CatalogItemsLoaded>(_onLoaded);
    on<CatalogSearchChanged>(_onSearchChanged);
    on<CatalogFilterChanged>(_onFilterChanged);
    on<CatalogItemCreated>(_onCreated);
    on<CatalogItemUpdated>(_onUpdated);
    on<CatalogItemDeleted>(_onDeleted);
  }

  final GetCatalogItems _getItems;
  final CreateCatalogItem _createItem;
  final UpdateCatalogItem _updateItem;
  final DeleteCatalogItem _deleteItem;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    CatalogItemsLoaded event,
    Emitter<CatalogState> emit,
  ) async {
    if (state.items.isEmpty) {
      emit(state.copyWith(status: CatalogLoadStatus.loading, clearError: true));
    }
    final result = await _getItems(
      state.searchQuery.trim().isEmpty ? null : state.searchQuery,
    );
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

  void _onSearchChanged(
    CatalogSearchChanged event,
    Emitter<CatalogState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(
    CatalogFilterChanged event,
    Emitter<CatalogState> emit,
  ) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onCreated(
    CatalogItemCreated event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _createItem(
      CreateCatalogItemParams(
        name: event.name,
        itemType: event.itemType,
        weight: event.weight,
        description: event.description,
        process: event.process,
        surfaceArea: event.surfaceArea,
        micron: event.micron,
        unitFormat: event.unitFormat,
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
            bannerTitle: '${created.name} added',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onUpdated(
    CatalogItemUpdated event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _updateItem(
      UpdateCatalogItemParams(
        id: event.id,
        name: event.name,
        itemType: event.itemType,
        weight: event.weight,
        description: event.description,
        process: event.process,
        surfaceArea: event.surfaceArea,
        micron: event.micron,
        unitFormat: event.unitFormat,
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
      onSuccess: (updated) async {
        await _soundService.play(WarehouseSound.qcVerified);
        final next = state.items
            .map((i) => i.id == updated.id ? updated : i)
            .toList();
        emit(
          state.copyWith(
            items: next,
            bannerTitle: '${updated.name} updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onDeleted(
    CatalogItemDeleted event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _deleteItem(event.id);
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
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        final next = state.items.where((i) => i.id != event.id).toList();
        emit(
          state.copyWith(
            items: next,
            bannerTitle: 'Item deleted',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
