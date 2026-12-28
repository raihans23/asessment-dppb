import '../utils/json_helpers.dart';
import 'user.dart';

/// Sesi login: access token, refresh token, dan profil pengguna.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.refreshToken,
    required this.expiresAt,
    required this.user,
  });

  final String token;
  final String refreshToken;
  final DateTime expiresAt;
  final User user;

  /// Token dianggap kedaluwarsa 30 detik lebih awal agar tidak gagal di jalan.
  bool get isExpired =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(seconds: 30)));

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];

    return AuthSession(
      token: JsonHelpers.asString(json['token']),
      refreshToken: JsonHelpers.asString(json['refresh_token']),
      expiresAt:
          JsonHelpers.asDateTime(json['expires_at']) ??
          DateTime.now().add(const Duration(hours: 1)),
      user: userJson is Map<String, dynamic>
          ? User.fromJson(userJson)
          : const User(id: 0, name: '', username: ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'refresh_token': refreshToken,
      'expires_at': expiresAt.toIso8601String(),
      'user': user.toJson(),
    };
  }
}
