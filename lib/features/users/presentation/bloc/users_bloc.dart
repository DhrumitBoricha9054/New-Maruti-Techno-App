import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/features/users/domain/entities/app_user.dart';
import 'package:flutter_application_1/features/users/domain/usecases/manage_users.dart';

enum UsersRoleFilter { all, admin, operator, viewer }

sealed class UsersEvent extends Equatable {
  const UsersEvent();

  @override
  List<Object?> get props => const [];
}

final class UsersLoaded extends UsersEvent {
  const UsersLoaded();
}

final class UsersSearchChanged extends UsersEvent {
  const UsersSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class UsersRoleFilterChanged extends UsersEvent {
  const UsersRoleFilterChanged(this.filter);
  final UsersRoleFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class UserCreated extends UsersEvent {
  const UserCreated({
    required this.username,
    required this.fullName,
    required this.password,
    required this.role,
    this.platform = 'both',
    this.isActive = true,
    this.pageAccess,
  });

  final String username;
  final String fullName;
  final String password;
  final String role;
  final String platform;
  final bool isActive;
  final List<String>? pageAccess;

  @override
  List<Object?> get props => [
        username,
        fullName,
        password,
        role,
        platform,
        isActive,
        pageAccess,
      ];
}

final class UserUpdated extends UsersEvent {
  const UserUpdated({
    required this.id,
    required this.fullName,
    required this.role,
    this.platform,
    required this.isActive,
    required this.pageAccess,
  });

  final int id;
  final String fullName;
  final String role;
  final String? platform;
  final bool isActive;
  final List<String> pageAccess;

  @override
  List<Object?> get props =>
      [id, fullName, role, platform, isActive, pageAccess];
}

final class UserStatusToggled extends UsersEvent {
  const UserStatusToggled({required this.id, required this.isActive});

  final int id;
  final bool isActive;

  @override
  List<Object?> get props => [id, isActive];
}

final class UserPasswordReset extends UsersEvent {
  const UserPasswordReset({required this.id, required this.password});

  final int id;
  final String password;

  @override
  List<Object?> get props => [id, password];
}

final class UserDeleted extends UsersEvent {
  const UserDeleted(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

enum UsersLoadStatus { initial, loading, loaded, failure }

class UsersState extends Equatable {
  const UsersState({
    this.status = UsersLoadStatus.initial,
    this.users = const [],
    this.roleFilter = UsersRoleFilter.all,
    this.searchQuery = '',
    this.bannerTitle,
    this.bannerTick = 0,
    this.errorMessage,
    this.errorTick = 0,
  });

  final UsersLoadStatus status;
  final List<AppUser> users;
  final UsersRoleFilter roleFilter;
  final String searchQuery;
  final String? bannerTitle;
  final int bannerTick;
  final String? errorMessage;
  final int errorTick;

  List<AppUser> get filteredUsers {
    final q = searchQuery.trim().toLowerCase();
    return users.where((u) {
      final matchesRole = switch (roleFilter) {
        UsersRoleFilter.all => true,
        UsersRoleFilter.admin => u.role.toLowerCase() == 'admin',
        UsersRoleFilter.operator => u.role.toLowerCase() == 'operator',
        UsersRoleFilter.viewer => u.role.toLowerCase() == 'viewer',
      };
      if (!matchesRole) return false;
      if (q.isEmpty) return true;
      return u.username.toLowerCase().contains(q) ||
          u.fullName.toLowerCase().contains(q);
    }).toList();
  }

  UsersState copyWith({
    UsersLoadStatus? status,
    List<AppUser>? users,
    UsersRoleFilter? roleFilter,
    String? searchQuery,
    String? bannerTitle,
    int? bannerTick,
    String? errorMessage,
    bool clearError = false,
    int? errorTick,
  }) {
    return UsersState(
      status: status ?? this.status,
      users: users ?? this.users,
      roleFilter: roleFilter ?? this.roleFilter,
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
        users,
        roleFilter,
        searchQuery,
        bannerTitle,
        bannerTick,
        errorMessage,
        errorTick,
      ];
}

class UsersBloc extends Bloc<UsersEvent, UsersState> {
  UsersBloc({
    required this._getUsers,
    required this._createUser,
    required this._updateUser,
    required this._toggleStatus,
    required this._resetPassword,
    required this._deleteUser,
    required this._soundService,
  }) : super(const UsersState()) {
    on<UsersLoaded>(_onLoaded);
    on<UsersSearchChanged>(_onSearchChanged);
    on<UsersRoleFilterChanged>(_onRoleFilterChanged);
    on<UserCreated>(_onCreated);
    on<UserUpdated>(_onUpdated);
    on<UserStatusToggled>(_onStatusToggled);
    on<UserPasswordReset>(_onPasswordReset);
    on<UserDeleted>(_onDeleted);
  }

  final GetUsers _getUsers;
  final CreateUser _createUser;
  final UpdateUser _updateUser;
  final ToggleUserStatus _toggleStatus;
  final ResetUserPassword _resetPassword;
  final DeleteUser _deleteUser;
  final SoundEffectService _soundService;

  Future<void> _onLoaded(UsersLoaded event, Emitter<UsersState> emit) async {
    if (state.users.isEmpty) {
      emit(state.copyWith(status: UsersLoadStatus.loading, clearError: true));
    }
    final result = await _getUsers();
    result.fold(
      onFailure: (failure) => emit(
        state.copyWith(
          status: UsersLoadStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      onSuccess: (users) => emit(
        state.copyWith(
          status: UsersLoadStatus.loaded,
          users: users,
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(UsersSearchChanged event, Emitter<UsersState> emit) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onRoleFilterChanged(
    UsersRoleFilterChanged event,
    Emitter<UsersState> emit,
  ) {
    emit(state.copyWith(roleFilter: event.filter));
  }

  Future<void> _onCreated(UserCreated event, Emitter<UsersState> emit) async {
    final result = await _createUser(
      CreateUserParams(
        username: event.username,
        fullName: event.fullName,
        password: event.password,
        role: event.role,
        platform: event.platform,
        isActive: event.isActive,
        pageAccess: event.pageAccess,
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
            users: [created, ...state.users],
            bannerTitle: '${created.username} created',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onUpdated(UserUpdated event, Emitter<UsersState> emit) async {
    final result = await _updateUser(
      UpdateUserParams(
        id: event.id,
        fullName: event.fullName,
        role: event.role,
        platform: event.platform,
        isActive: event.isActive,
        pageAccess: event.pageAccess,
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
        final next = state.users
            .map((u) => u.id == updated.id ? updated : u)
            .toList();
        emit(
          state.copyWith(
            users: next,
            bannerTitle: '${updated.username} updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onStatusToggled(
    UserStatusToggled event,
    Emitter<UsersState> emit,
  ) async {
    final result = await _toggleStatus(
      ToggleUserStatusParams(id: event.id, isActive: event.isActive),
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
      onSuccess: (active) async {
        await _soundService.play(WarehouseSound.statusUpdated);
        final next = state.users
            .map(
              (u) => u.id == event.id
                  ? AppUser(
                      id: u.id,
                      username: u.username,
                      fullName: u.fullName,
                      role: u.role,
                      isActive: active,
                      pageAccess: u.pageAccess,
                      lastLoginAt: u.lastLoginAt,
                      createdAt: u.createdAt,
                    )
                  : u,
            )
            .toList();
        emit(
          state.copyWith(
            users: next,
            bannerTitle: active ? 'User activated' : 'User deactivated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onPasswordReset(
    UserPasswordReset event,
    Emitter<UsersState> emit,
  ) async {
    final result = await _resetPassword(
      ResetUserPasswordParams(id: event.id, password: event.password),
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
      onSuccess: (_) async {
        await _soundService.play(WarehouseSound.qcVerified);
        emit(
          state.copyWith(
            bannerTitle: 'Password updated',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _onDeleted(UserDeleted event, Emitter<UsersState> emit) async {
    final result = await _deleteUser(event.id);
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
        final next = state.users.where((u) => u.id != event.id).toList();
        emit(
          state.copyWith(
            users: next,
            bannerTitle: 'User deleted',
            bannerTick: state.bannerTick + 1,
          ),
        );
      },
    );
  }
}
