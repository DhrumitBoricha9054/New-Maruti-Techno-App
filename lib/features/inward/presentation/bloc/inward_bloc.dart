import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/utils/search_utils.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/manage_inward_receipts.dart';

enum InwardFilter { all, pending, partial, completed }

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

final class InwardDatePartyFilterUpdated extends InwardEvent {
  const InwardDatePartyFilterUpdated({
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

final class InwardReceiptCreated extends InwardEvent {
  const InwardReceiptCreated({
    this.inwardNo,
    this.referenceNo = '',
    required this.entryDate,
    required this.customerId,
    this.note = '',
    required this.items,
  });

  final String? inwardNo;
  final String referenceNo;
  final String entryDate;
  final int customerId;
  final String note;
  final List<InwardLineInput> items;

  @override
  List<Object?> get props =>
      [inwardNo, referenceNo, entryDate, customerId, note, items];
}

final class InwardReceiptUpdated extends InwardEvent {
  const InwardReceiptUpdated({
    required this.id,
    this.inwardNo,
    this.referenceNo = '',
    required this.entryDate,
    required this.customerId,
    this.note = '',
    required this.items,
  });

  final int id;
  final String? inwardNo;
  final String referenceNo;
  final String entryDate;
  final int customerId;
  final String note;
  final List<InwardLineInput> items;

  @override
  List<Object?> get props =>
      [id, inwardNo, referenceNo, entryDate, customerId, note, items];
}

final class InwardReceiptDeleted extends InwardEvent {
  const InwardReceiptDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

enum InwardLoadStatus { initial, loading, loaded, failure }

class InwardState extends Equatable {
  const InwardState({
    this.status = InwardLoadStatus.initial,
    this.receipts = const [],
    this.filter = InwardFilter.all,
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

  final InwardLoadStatus status;
  final List<InwardReceipt> receipts;
  final InwardFilter filter;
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

  List<InwardReceipt> get filteredReceipts {
    return receipts.where((r) {
      final matchesFilter = switch (filter) {
        InwardFilter.all => true,
        InwardFilter.pending => r.status == InwardStatus.pending,
        InwardFilter.partial => r.status == InwardStatus.partial,
        InwardFilter.completed => r.status == InwardStatus.completed,
      };
      if (!matchesFilter) return false;
      return matchesMultiPartSearch(searchQuery, [
        r.inwardNo,
        r.referenceNo,
        r.customerName,
        r.note,
        ...r.items.map((l) => l.itemName),
      ]);
    }).toList();
  }

  int get pendingCount =>
      receipts.where((r) => r.status == InwardStatus.pending).length;

  int get partialCount =>
      receipts.where((r) => r.status == InwardStatus.partial).length;

  int get completedCount =>
      receipts.where((r) => r.status == InwardStatus.completed).length;

  InwardState copyWith({
    InwardLoadStatus? status,
    List<InwardReceipt>? receipts,
    InwardFilter? filter,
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
    return InwardState(
      status: status ?? this.status,
      receipts: receipts ?? this.receipts,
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
        receipts,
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

class InwardBloc extends Bloc<InwardEvent, InwardState> {
  InwardBloc({
    required this._getReceipts,
    required this._createReceipt,
    required this._updateReceipt,
    required this._deleteReceipt,
    required this._soundService,
  }) : super(const InwardState()) {
    on<InwardReceiptsLoaded>(_onLoaded);
    on<InwardSearchChanged>(_onSearchChanged);
    on<InwardFilterChanged>(_onFilterChanged);
    on<InwardDatePartyFilterUpdated>(_onDatePartyFilterUpdated);
    on<InwardReceiptCreated>(_onCreateReceipt);
    on<InwardReceiptUpdated>(_onUpdateReceipt);
    on<InwardReceiptDeleted>(_onDeleteReceipt);
  }

  final GetInwardReceipts _getReceipts;
  final CreateInwardReceipt _createReceipt;
  final UpdateInwardReceipt _updateReceipt;
  final DeleteInwardReceipt _deleteReceipt;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    InwardReceiptsLoaded event,
    Emitter<InwardState> emit,
  ) async {
    if (state.receipts.isEmpty) {
      emit(state.copyWith(status: InwardLoadStatus.loading, clearError: true));
    }
    final result = state.hasRemoteFilter
        ? await _getReceipts(
            GetInwardReceiptsParams(
              from: state.fromDate.isEmpty ? null : state.fromDate,
              to: state.toDate.isEmpty ? null : state.toDate,
              customerId: state.customerId,
            ),
          )
        : await _getReceipts();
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

  Future<void> _onDatePartyFilterUpdated(
    InwardDatePartyFilterUpdated event,
    Emitter<InwardState> emit,
  ) async {
    emit(
      state.copyWith(
        fromDate: event.fromDate,
        toDate: event.toDate,
        customerId: event.customerId,
        clearCustomer: event.customerId == null,
      ),
    );
    await _onLoaded(const InwardReceiptsLoaded(), emit);
  }

  Future<void> _onCreateReceipt(
    InwardReceiptCreated event,
    Emitter<InwardState> emit,
  ) async {
    final result = await _createReceipt(
      InwardEntryParams(
        inwardNo: event.inwardNo,
        referenceNo: event.referenceNo,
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
        await _soundService.play(WarehouseSound.statusUpdated);
        emit(
          state.copyWith(
            receipts: [created, ...state.receipts],
            bannerTitle: '${created.inwardNo} created',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onUpdateReceipt(
    InwardReceiptUpdated event,
    Emitter<InwardState> emit,
  ) async {
    emit(state.copyWith(activeActionId: event.id));
    final result = await _updateReceipt(
      InwardEntryParams(
        id: event.id,
        inwardNo: event.inwardNo,
        referenceNo: event.referenceNo,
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
        await _soundService.play(WarehouseSound.qcVerified);
        final next = state.receipts
            .map((r) => r.id == updated.id ? updated : r)
            .toList();
        emit(
          state.copyWith(
            clearActiveAction: true,
            receipts: next,
            bannerTitle: '${updated.inwardNo} updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onDeleteReceipt(
    InwardReceiptDeleted event,
    Emitter<InwardState> emit,
  ) async {
    emit(state.copyWith(activeActionId: event.id));
    final result = await _deleteReceipt(event.id);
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
        final next = state.receipts.where((r) => r.id != event.id).toList();
        emit(
          state.copyWith(
            clearActiveAction: true,
            receipts: next,
            bannerTitle: 'Inward entry deleted',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
