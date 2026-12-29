import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';

class UserSessionModel {
  const UserSessionModel({
    required this.id,
    required this.username,
    required this.fullName,
    required this.firstName,
    required this.initials,
    required this.role,
    this.platform = UserPlatform.both,
    required this.pageAccess,
    this.hubName = 'New Maruti Techno',
    this.isActive = true,
    this.pinEnabled = false,
    this.biometricEnabled = false,
  });

  final String id;
  final String username;
  final String fullName;
  final String firstName;
  final String initials;
  final String role;
  final String platform;
  final List<String> pageAccess;
  final String hubName;
  final bool isActive;
  final bool pinEnabled;
  final bool biometricEnabled;

  factory UserSessionModel.fromJson(
    Map<String, dynamic> json, {
    String hubName = 'New Maruti Techno',
  }) {
    final username = (json['username'] ?? '').toString();
    final rawFullName = (json['fullName'] ?? username).toString().trim();
    final fullName = rawFullName.isEmpty ? username : rawFullName;
    final parts = fullName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();

    final firstName = parts.isNotEmpty ? parts.first : username;
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (firstName.length >= 2
            ? firstName.substring(0, 2).toUpperCase()
            : firstName.toUpperCase());

    final rawAccess = json['pageAccess'];
    final pageAccess = rawAccess is List
        ? rawAccess.map((e) => e.toString()).toList()
        : const <String>[];

    return UserSessionModel(
      id: (json['id'] ?? '').toString(),
      username: username,
      fullName: fullName,
      firstName: firstName,
      initials: initials.isEmpty ? 'OP' : initials,
      role: (json['role'] ?? 'operator').toString(),
      platform: UserPlatform.normalize(json['platform']?.toString()),
      pageAccess: pageAccess,
      hubName: (json['hubName'] ?? hubName).toString(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      pinEnabled: json['pinEnabled'] == true,
      biometricEnabled: json['biometricEnabled'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'fullName': fullName,
      'role': role,
      'platform': platform,
      'pageAccess': pageAccess,
      'hubName': hubName,
      'isActive': isActive,
      'pinEnabled': pinEnabled,
      'biometricEnabled': biometricEnabled,
    };
  }

  UserSession toEntity() {
    return UserSession(
      id: id,
      username: username,
      fullName: fullName,
      firstName: firstName,
      initials: initials,
      role: role,
      platform: platform,
      pageAccess: pageAccess,
      hubName: hubName,
      isActive: isActive,
      pinEnabled: pinEnabled,
      biometricEnabled: biometricEnabled,
    );
  }
}
