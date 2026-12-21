import 'package:equatable/equatable.dart';

/// Authenticated warehouse operator session entity.
class UserSession extends Equatable {
  const UserSession({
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

  @override
  List<Object?> get props => [id, fullName, firstName, initials, email, hubName, role];
}
