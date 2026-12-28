import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';

/// Application user entity from `/api/users` (Admin User Management).
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.platform = UserPlatform.both,
    required this.isActive,
    required this.pageAccess,
    this.lastLoginAt = '',
    this.createdAt = '',
  });

  final int id;
  final String username;
  final String fullName;
  final String role;
  final String platform;
  final bool isActive;
  final List<String> pageAccess;
  final String lastLoginAt;
  final String createdAt;

  @override
  List<Object?> get props => [
        id,
        username,
        fullName,
        role,
        platform,
        isActive,
        pageAccess,
        lastLoginAt,
        createdAt,
      ];
}
