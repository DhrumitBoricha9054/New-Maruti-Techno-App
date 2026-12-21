import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/manage_inward_receipts.dart';

enum InwardFilter { all, pendingQc, received }

sealed class InwardEvent extends Equatable {
  const InwardEvent();

  @override
  List<Object?> get props => const [];
}

final class InwardReceiptsLoaded extends InwardEvent {
  const InwardReceiptsLoaded();
}

final class InwardSearchChanged extends InwardEvent {
  const InwardSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class InwardFilterChanged extends InwardEvent {
  const InwardFilterChanged(this.filter);
  final InwardFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class InwardQcVerifyRequested extends InwardEvent {
  const InwardQcVerifyRequested(this.receiptId);
  final String receiptId;

  @override
  List<Object?> get props => [receiptId];
}

final class InwardReceiptCreated extends InwardEvent {
  const InwardReceiptCreated({
    required this.supplierName,
    required this.itemName,
    required this.quantity,
    required this.dock,
  });

  final String supplierName;
  final String itemName;
  final int quantity;
  final String dock;

  @override
  List<Object?> get props => [supplierName, itemName, quantity, dock];
}

enum InwardLoadStatus { initial, loading, loaded, failure }

class InwardState extends Equatable {
  const InwardState({
    this.status = InwardLoadStatus.initial,
    this.receipts = const [],
    this.filter = InwardFilter.all,
    this.searchQuery = '',
    this.activeActionId,
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final InwardLoadStatus status;
  final List<InwardReceipt> receipts;
  final InwardFilter filter;
  final String searchQuery;
  final String? activeActionId;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  List<InwardReceipt> get filteredReceipts {
    final q = searchQuery.trim().toLowerCase();
    return receipts.where((r) {
      final matchesFilter = switch (filter) {
        InwardFilter.all => true,
        InwardFilter.pendingQc => r.status == InwardStatus.pendingQc,
        InwardFilter.received => r.status == InwardStatus.received,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return r.id.toLowerCase().contains(q) ||
          r.supplierName.toLowerCase().contains(q) ||
          r.itemName.toLowerCase().contains(q);
    }).toList();
  }

  int get pendingCount =>
      receipts.where((r) => r.status == InwardStatus.pendingQc).length;

  int get receivedCount =>
      receipts.where((r) => r.status == InwardStatus.received).length;

  InwardState copyWith({
    InwardLoadStatus? status,
    List<InwardReceipt>? receipts,
    InwardFilter? filter,
    String? searchQuery,
    String? activeActionId,
    bool clearActiveAction = false,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return InwardState(
      status: status ?? this.status,
      receipts: receipts ?? this.receipts,
      filter: filter ?? this.filter,
      searchQuery: searchQuery ?? this.searchQuery,
      activeActionId: clearActiveAction ? null : (activeActionId ?? this.activeActionId),
      bannerTitle: bannerTitle ?? this.bannerTitle,
      bannerTick: bannerTick ?? this.bannerTick,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorTick: errorTick ?? this.errorTick,
    );
  }

  @override
  List<Object?> get props => [
        status,
        receipts,
        filter,
        searchQuery,
        activeActionId,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class InwardBloc extends Bloc<InwardEvent, InwardState> {
  InwardBloc({
    required this._getReceipts,
    required this._verifyQc,
    required this._createReceipt,
    required this._soundService,
  }) : super(const InwardState()) {
    on<InwardReceiptsLoaded>(_onLoaded);
    on<InwardSearchChanged>(_onSearchChanged);
    on<InwardFilterChanged>(_onFilterChanged);
    on<InwardQcVerifyRequested>(_onVerifyQc);
    on<InwardReceiptCreated>(_onCreateReceipt);
  }

  final GetInwardReceipts _getReceipts;
  final VerifyInwardQc _verifyQc;
  final CreateInwardReceipt _createReceipt;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    InwardReceiptsLoaded event,
    Emitter<InwardState> emit,
  ) async {
    if (state.receipts.isEmpty) {
      emit(state.copyWith(status: InwardLoadStatus.loading, clearError: true));
    }
    final result = await _getReceipts(const NoParams());
    result.fold(
      onFailure: (failure) => emit(
        state.copyWith(
          status: InwardLoadStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      onSuccess: (receipts) => emit(
        state.copyWith(
          status: InwardLoadStatus.loaded,
          receipts: receipts,
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(InwardSearchChanged event, Emitter<InwardState> emit) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(InwardFilterChanged event, Emitter<InwardState> emit) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onVerifyQc(
    InwardQcVerifyRequested event,
    Emitter<InwardState> emit,
  ) async {
    emit(state.copyWith(activeActionId: event.receiptId));
    final result = await _verifyQc(event.receiptId);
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
        await _soundService.play(WarehouseSound.qcVerified);
        final nextList = state.receipts
            .map((r) => r.id == updated.id ? updated : r)
            .toList();
        emit(
          state.copyWith(
            clearActiveAction: true,
            receipts: nextList,
            bannerTitle: '${updated.id} QC verified',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onCreateReceipt(
    InwardReceiptCreated event,
    Emitter<InwardState> emit,
  ) async {
    final result = await _createReceipt(
      CreateInwardReceiptParams(
        supplierName: event.supplierName,
        itemName: event.itemName,
        quantity: event.quantity,
        dock: event.dock,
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
            receipts: [created, ...state.receipts],
            bannerTitle: '${created.id} logged at ${created.dock}',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
