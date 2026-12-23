import 'package:shared_preferences/shared_preferences.dart';

/// Stores the JWT with shared_preferences.
///
/// This is the storage that works on Flutter Web (localStorage) and on
/// every other platform — the token is the only secret the app holds.
class TokenStorage {
  static const _key = 'jabchay_jwt';

  Future<String?> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_key);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, token);
    } catch (_) {
      // Storage unavailable — the user simply stays signed out.
    }
  }

  Future<void> delete() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {
      // Ignored.
    }
  }
}
