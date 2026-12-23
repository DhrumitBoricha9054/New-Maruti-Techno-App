import 'package:equatable/equatable.dart';

/// Application user entity from `/api/users` (Admin User Management).
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.isActive,
    required this.pageAccess,
    this.lastLoginAt = '',
    this.createdAt = '',
  });

  final int id;
  final String username;
  final String fullName;
  final String role;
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
        isActive,
        pageAccess,
        lastLoginAt,
        createdAt,
      ];
}
