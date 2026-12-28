import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/users/domain/entities/app_user.dart';

class AppUserModel {
  const AppUserModel({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.platform,
    required this.isActive,
    required this.pageAccess,
    required this.lastLoginAt,
    required this.createdAt,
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

  factory AppUserModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawAccess = json['pageAccess'];
    return AppUserModel(
      id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      username: (json['username'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      role: (json['role'] ?? 'operator').toString(),
      platform: UserPlatform.normalize(json['platform']?.toString()),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      pageAccess: rawAccess is List
          ? rawAccess.map((e) => e.toString()).toList()
          : const <String>[],
      lastLoginAt: (json['lastLoginAt'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  AppUser toEntity() {
    return AppUser(
      id: id,
      username: username,
      fullName: fullName,
      role: role,
      platform: platform,
      isActive: isActive,
      pageAccess: pageAccess,
      lastLoginAt: lastLoginAt,
      createdAt: createdAt,
    );
  }
}
