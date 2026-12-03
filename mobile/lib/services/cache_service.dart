import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  static const _tokenKey = 'jwt_token';
  static const _roleKey = 'user_role';
  static const _nomKey = 'user_nom';

  static const _toilettesCacheKey = 'toilettes_cache_data';

  static Future<void> saveToilettesCache(String jsonString) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_toilettesCacheKey, jsonString);
  }

  static Future<String?> getToilettesCache() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_toilettesCacheKey);
  }

  static Future<void> saveAuth(String token, String role, String nom) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_roleKey, role);
    await prefs.setString(_nomKey, nom);
  }

  static Future<String?> getToken() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);
  static Future<String?> getRole() async =>
      (await SharedPreferences.getInstance()).getString(_roleKey);
  static Future<String?> getNom() async =>
      (await SharedPreferences.getInstance()).getString(_nomKey);

  static Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_roleKey);
    await prefs.remove(_nomKey);
  }
}
