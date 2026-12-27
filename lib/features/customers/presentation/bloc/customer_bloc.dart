import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/domain/usecases/manage_customers.dart';

enum PartyFilter { all, customer, supplier }

sealed class CustomerEvent extends Equatable {
  const CustomerEvent();

  @override
  List<Object?> get props => const [];
}

final class CustomersLoaded extends CustomerEvent {
  const CustomersLoaded();
}

final class CustomerSearchChanged extends CustomerEvent {
  const CustomerSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class CustomerFilterChanged extends CustomerEvent {
  const CustomerFilterChanged(this.filter);
  final PartyFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class CustomerCreated extends CustomerEvent {
  const CustomerCreated({
    required this.name,
    this.partyType = PartyType.customer,
    this.phone = '',
    this.email = '',
    this.itemIds = const [],
  });

  final String name;
  final PartyType partyType;
  final String phone;
  final String email;
  final List<int> itemIds;

  @override
  List<Object?> get props => [name, partyType, phone, email, itemIds];
}

final class CustomerUpdated extends CustomerEvent {
  const CustomerUpdated({
    required this.id,
    required this.name,
    this.partyType = PartyType.customer,
    this.phone = '',
    this.email = '',
    this.itemIds = const [],
  });

  final int id;
  final String name;
  final PartyType partyType;
  final String phone;
  final String email;
  final List<int> itemIds;

  @override
  List<Object?> get props => [id, name, partyType, phone, email, itemIds];
}

final class CustomerDeleted extends CustomerEvent {
  const CustomerDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

enum CustomerLoadStatus { initial, loading, loaded, failure }

class CustomerState extends Equatable {
  const CustomerState({
    this.status = CustomerLoadStatus.initial,
    this.customers = const [],
    this.filter = PartyFilter.all,
    this.searchQuery = '',
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final CustomerLoadStatus status;
  final List<Customer> customers;
  final PartyFilter filter;
  final String searchQuery;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  List<Customer> get customerParties =>
      customers.where((c) => c.partyType == PartyType.customer).toList();

  List<Customer> get supplierParties =>
      customers.where((c) => c.partyType == PartyType.supplier).toList();

  List<Customer> get filteredCustomers {
    final q = searchQuery.trim().toLowerCase();
    return customers.where((c) {
      final matchesFilter = switch (filter) {
        PartyFilter.all => true,
        PartyFilter.customer => c.partyType == PartyType.customer,
        PartyFilter.supplier => c.partyType == PartyType.supplier,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q);
    }).toList();
  }

  CustomerState copyWith({
    CustomerLoadStatus? status,
    List<Customer>? customers,
    PartyFilter? filter,
    String? searchQuery,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return CustomerState(
      status: status ?? this.status,
      customers: customers ?? this.customers,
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
        customers,
        filter,
        searchQuery,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class CustomerBloc extends Bloc<CustomerEvent, CustomerState> {
  CustomerBloc({
    required this._getCustomers,
    required this._createCustomer,
    required this._updateCustomer,
    required this._deleteCustomer,
    required this._soundService,
  }) : super(const CustomerState()) {
    on<CustomersLoaded>(_onLoaded);
    on<CustomerSearchChanged>(_onSearchChanged);
    on<CustomerFilterChanged>(_onFilterChanged);
    on<CustomerCreated>(_onCreated);
    on<CustomerUpdated>(_onUpdated);
    on<CustomerDeleted>(_onDeleted);
  }

  final GetCustomers _getCustomers;
  final CreateCustomer _createCustomer;
  final UpdateCustomer _updateCustomer;
  final DeleteCustomer _deleteCustomer;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(
    CustomersLoaded event,
    Emitter<CustomerState> emit,
  ) async {
    if (state.customers.isEmpty) {
      emit(state.copyWith(status: CustomerLoadStatus.loading, clearError: true));
    }
    final result = await _getCustomers();
    result.fold(
      onFailure: (failure) => emit(
        state.copyWith(
          status: CustomerLoadStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      onSuccess: (customers) => emit(
        state.copyWith(
          status: CustomerLoadStatus.loaded,
          customers: customers,
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(
    CustomerSearchChanged event,
    Emitter<CustomerState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(
    CustomerFilterChanged event,
    Emitter<CustomerState> emit,
  ) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onCreated(
    CustomerCreated event,
    Emitter<CustomerState> emit,
  ) async {
    final result = await _createCustomer(
      CustomerParams(
        name: event.name,
        partyType: event.partyType,
        phone: event.phone,
        email: event.email,
        itemIds: event.itemIds,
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
            customers: [created, ...state.customers],
            bannerTitle: '${created.name} added',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onUpdated(
    CustomerUpdated event,
    Emitter<CustomerState> emit,
  ) async {
    final result = await _updateCustomer(
      CustomerParams(
        id: event.id,
        name: event.name,
        partyType: event.partyType,
        phone: event.phone,
        email: event.email,
        itemIds: event.itemIds,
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
        final next = state.customers
            .map((c) => c.id == updated.id ? updated : c)
            .toList();
        emit(
          state.copyWith(
            customers: next,
            bannerTitle: '${updated.name} updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onDeleted(
    CustomerDeleted event,
    Emitter<CustomerState> emit,
  ) async {
    final result = await _deleteCustomer(event.id);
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
        final next = state.customers.where((c) => c.id != event.id).toList();
        emit(
          state.copyWith(
            customers: next,
            bannerTitle: 'Party deleted',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
