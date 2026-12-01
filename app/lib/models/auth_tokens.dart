import 'user_role.dart';

/// The tokens of one signed-in session, as AUTH_API.md returns them from
/// register, login and refresh (the "common token response").
///
/// Kept only in memory and in `SecureTokenStore` (Android Keystore through
/// flutter_secure_storage); never in SharedPreferences, logs or analytics.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.accessExpiresAt,
    required this.refreshToken,
    required this.refreshExpiresAt,
    required this.userId,
    required this.role,
  });

  final String accessToken;

  /// Worked out on this phone from `accessTokenExpiresIn` (900 seconds).
  final DateTime accessExpiresAt;

  /// Opaque, single use: every refresh returns a new one (rotation).
  final String refreshToken;

  /// Absolute end of the session (30 days after sign-in).
  final DateTime refreshExpiresAt;
  final String userId;
  final UserRole role;

  /// Parses the common token response; throws [FormatException] when any
  /// field is missing or of the wrong type, so a broken reply never starts a
  /// session.
  factory AuthTokens.fromTokenResponse(
    Map<String, dynamic> json,
    DateTime receivedAt,
  ) {
    final user = json['user'];
    final expiresIn = json['accessTokenExpiresIn'];
    if (json['tokenType'] != 'Bearer' ||
        expiresIn is! int ||
        expiresIn <= 0 ||
        user is! Map) {
      throw const FormatException('Invalid token response');
    }
    return AuthTokens(
      accessToken: _token(json['accessToken']),
      accessExpiresAt: receivedAt.add(Duration(seconds: expiresIn)),
      refreshToken: _token(json['refreshToken']),
      refreshExpiresAt: _date(json['refreshTokenExpiresAt']),
      userId: _id(user['id']),
      role: _role(user['role']),
    );
  }

  /// The stored form (secure storage only).
  Map<String, String> toStorage() => {
    'accessToken': accessToken,
    'accessExpiresAt': accessExpiresAt.toUtc().toIso8601String(),
    'refreshToken': refreshToken,
    'refreshExpiresAt': refreshExpiresAt.toUtc().toIso8601String(),
    'userId': userId,
    'role': role.name,
  };

  factory AuthTokens.fromStorage(Map<String, dynamic> json) => AuthTokens(
    accessToken: _token(json['accessToken']),
    accessExpiresAt: _date(json['accessExpiresAt']),
    refreshToken: _token(json['refreshToken']),
    refreshExpiresAt: _date(json['refreshExpiresAt']),
    userId: _id(json['userId']),
    role: _role(json['role']),
  );

  bool refreshExpired(DateTime now) => !now.isBefore(refreshExpiresAt);

  /// True shortly before the access token expires, so it is refreshed
  /// before a request instead of after a refusal.
  bool accessExpiresSoon(DateTime now) =>
      !now.isBefore(accessExpiresAt.subtract(const Duration(seconds: 30)));

  static String _token(Object? value) {
    if (value is! String || value.isEmpty) {
      throw const FormatException('Invalid token');
    }
    return value;
  }

  static String _id(Object? value) {
    if (value is! String || !RegExp(r'^[1-9][0-9]{0,19}$').hasMatch(value)) {
      throw const FormatException('Invalid user id');
    }
    return value;
  }

  static DateTime _date(Object? value) {
    final date = value is String ? DateTime.tryParse(value) : null;
    if (date == null) throw const FormatException('Invalid date');
    return date;
  }

  static UserRole _role(Object? value) => UserRole.values.firstWhere(
    (role) => role.name == value,
    orElse: () => throw const FormatException('Invalid role'),
  );

  /// Never prints a token.
  @override
  String toString() => 'AuthTokens(user $userId, ${role.name})';
}
