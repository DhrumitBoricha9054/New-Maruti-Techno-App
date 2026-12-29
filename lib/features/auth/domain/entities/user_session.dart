import 'package:equatable/equatable.dart';

/// Page access keys supported by the New Maruti Techno RBAC API.
abstract final class PageAccessKey {
  static const String dashboard = 'dashboard';
  static const String inward = 'inward';
  static const String outward = 'outward';
  static const String pi = 'pi';
  static const String inventory = 'inventory';
  static const String employees = 'employees';
  static const String item = 'item';
  static const String customer = 'customer';
  static const String report = 'report';
  static const String users = 'users';
  static const String history = 'history';
}

abstract final class UserPlatform {
  static const String web = 'web';
  static const String mobile = 'mobile';
  static const String both = 'both';

  static String normalize(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    return switch (v) {
      web => web,
      mobile => mobile,
      _ => both,
    };
  }

  static String label(String platform) => switch (normalize(platform)) {
        web => 'Web Only',
        mobile => 'Mobile Only',
        _ => 'Web & Mobile',
      };
}

/// Authenticated warehouse operator session entity.
class UserSession extends Equatable {
  const UserSession({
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

  bool get isAdmin => role.toLowerCase() == 'admin';

  bool hasAccess(String pageKey) {
    if (pageKey == PageAccessKey.users || pageKey == PageAccessKey.history) {
      return isAdmin;
    }
    return isAdmin || pageAccess.contains(pageKey);
  }

  UserSession copyWith({
    bool? pinEnabled,
    bool? biometricEnabled,
  }) {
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
      pinEnabled: pinEnabled ?? this.pinEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    );
  }

  @override
  List<Object?> get props => [
        id,
        username,
        fullName,
        firstName,
        initials,
        role,
        platform,
        pageAccess,
        hubName,
        isActive,
        pinEnabled,
        biometricEnabled,
      ];
}
