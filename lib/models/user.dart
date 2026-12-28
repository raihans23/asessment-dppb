import '../utils/json_helpers.dart';

/// Data pengguna yang dikembalikan endpoint login / me / options.
class User {
  const User({
    required this.id,
    required this.name,
    required this.username,
    this.email = '',
    this.role = '',
  });

  final int id;
  final String name;
  final String username;
  final String email;
  final String role;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: JsonHelpers.asInt(json['id']),
      name: JsonHelpers.asString(json['name']),
      username: JsonHelpers.asString(json['username']),
      email: JsonHelpers.asString(json['email']),
      role: JsonHelpers.asString(json['role']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'username': username,
      'email': email,
      'role': role,
    };
  }
}
