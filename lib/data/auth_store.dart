import 'package:shared_preferences/shared_preferences.dart';

/// RF-01: recuerda la sesión una vez validada la huella.
class AuthStore {
  static const _key = 'fitflow.auth.v1';

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  Future<void> login() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, false);
  }
}