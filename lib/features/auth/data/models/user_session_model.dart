import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';

class UserSessionModel {
  const UserSessionModel({
    required this.id,
    required this.fullName,
    required this.firstName,
    required this.initials,
    required this.email,
    required this.hubName,
    required this.role,
  });

  final String id;
  final String fullName;
  final String firstName;
  final String initials;
  final String email;
  final String hubName;
  final String role;

  factory UserSessionModel.fromJson(Map<String, dynamic> json) {
    return UserSessionModel(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      firstName: json['firstName'] as String,
      initials: json['initials'] as String,
      email: json['email'] as String,
      hubName: json['hubName'] as String,
      role: json['role'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'firstName': firstName,
      'initials': initials,
      'email': email,
      'hubName': hubName,
      'role': role,
    };
  }

  UserSession toEntity() {
    return UserSession(
      id: id,
      fullName: fullName,
      firstName: firstName,
      initials: initials,
      email: email,
      hubName: hubName,
      role: role,
    );
  }
}
