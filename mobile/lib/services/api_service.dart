import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/toilette.dart';
import 'cache_service.dart';

class ApiService {
  // Récupère les en-têtes avec le Token JWT s'il existe
  static Future<Map<String, String>> _headers() async {
    final token = await CacheService.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- AUTHENTIFICATION ---
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final res = await http.post(Uri.parse('${Config.apiUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}));
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode != 200)
      throw Exception(data['erreur'] ?? 'Erreur de connexion');
    return data;
  }

  static Future<Map<String, dynamic>> register(
      String nom, String email, String password) async {
    final res = await http.post(Uri.parse('${Config.apiUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nom': nom, 'email': email, 'password': password}));
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode != 201)
      throw Exception(data['erreur'] ?? 'Erreur d\'inscription');
    return data;
  }

  // --- TOILETTES ---
  static Future<List<Toilette>> getToilettesProches(double lat, double lng,
      {double radius = 5000}) async {
    final res = await http.get(Uri.parse(
        '${Config.apiUrl}/toilettes?lat=$lat&lng=$lng&radius=$radius'));
    if (res.statusCode == 200) {
      final List list = jsonDecode(utf8.decode(res.bodyBytes))['toilettes'];
      return list.map((json) => Toilette.fromJson(json)).toList();
    }
    throw Exception('Erreur de chargement');
  }

  static Future<String> uploadPhoto(File image) async {
    final token = await CacheService.getToken();
    final request = http.MultipartRequest(
        'POST', Uri.parse('${Config.apiUrl}/contributions/photo'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('photo', image.path));
    final streamedRes = await request.send();
    final res = await http.Response.fromStream(streamedRes);
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode != 201)
      throw Exception(data['erreur'] ?? 'Erreur upload');
    return data['url'];
  }

  static Future<void> addToilette(
      {required double lat,
      required double lng,
      required String nom,
      required String type,
      required bool gratuit,
      int? prix,
      required bool pmr,
      String? telephone,
      String? photoUrl}) async {
    final res = await http.post(Uri.parse('${Config.apiUrl}/toilettes'),
        headers: await _headers(),
        body: jsonEncode({
          'nom': nom,
          'latitude': lat,
          'longitude': lng,
          'type': type,
          'gratuit': gratuit,
          'prix': prix,
          'accessible_pmr': pmr,
          'telephone_contact': telephone,
          'photo_url': photoUrl,
        }));
    if (res.statusCode != 201) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      throw Exception(data['erreur'] ?? 'Erreur lors de l\'ajout');
    }
  }

  // --- CONTRIBUTIONS / POINTS ---
  static Future<Map<String, dynamic>> getPoints() async {
    final res = await http.get(
        Uri.parse('${Config.apiUrl}/contributions/points'),
        headers: await _headers());
    if (res.statusCode == 200) return jsonDecode(utf8.decode(res.bodyBytes));
    throw Exception('Erreur');
  }

  static Future<List<dynamic>> getMesContributions() async {
    final res = await http.get(Uri.parse('${Config.apiUrl}/contributions/mes'),
        headers: await _headers());
    if (res.statusCode == 200)
      return jsonDecode(utf8.decode(res.bodyBytes))['contributions'];
    throw Exception('Erreur');
  }

  // --- ADMIN / MODÉRATION ---
  static Future<List<dynamic>> getAdminToilettes(String statut) async {
    final res = await http.get(
        Uri.parse('${Config.apiUrl}/admin/toilettes?statut=$statut'),
        headers: await _headers());
    if (res.statusCode == 200)
      return jsonDecode(utf8.decode(res.bodyBytes))['toilettes'];
    throw Exception('Erreur');
  }

  static Future<void> validerToilette(String id) async {
    final res = await http.patch(
        Uri.parse('${Config.apiUrl}/admin/toilettes/$id/valider'),
        headers: await _headers());
    if (res.statusCode != 200) throw Exception('Erreur validation');
  }

  // --- FILTRES ---
  static Future<List<Toilette>> getToilettesFiltrees(double lat, double lng,
      {double radius = 5000, bool? gratuit, bool? pmr}) async {
    String url = '${Config.apiUrl}/toilettes?lat=$lat&lng=$lng&radius=$radius';
    if (gratuit != null) url += '&gratuit=$gratuit';
    if (pmr != null) url += '&pmr=$pmr';

    final res = await http.get(Uri.parse(url));
    if (res.statusCode == 200) {
      final String rawJson = utf8.decode(res.bodyBytes);
      // On sauvegarde en cache pour le mode hors-ligne
      await CacheService.saveToilettesCache(rawJson);

      final List list = jsonDecode(rawJson)['toilettes'];
      return list.map((json) => Toilette.fromJson(json)).toList();
    }
    throw Exception('Erreur de chargement');
  }

  // --- RÉCOMPENSES ---
  static Future<List<dynamic>> getCatalogueRecompenses() async {
    final res = await http.get(
        Uri.parse('${Config.apiUrl}/contributions/recompenses'),
        headers: await _headers());
    if (res.statusCode == 200)
      return jsonDecode(utf8.decode(res.bodyBytes))['recompenses'];
    throw Exception('Erreur de chargement des récompenses');
  }

  static Future<void> demanderRecompense(String id) async {
    final res = await http.post(
        Uri.parse('${Config.apiUrl}/contributions/recompenses/$id/demander'),
        headers: await _headers());
    if (res.statusCode != 201) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      throw Exception(data['erreur'] ?? 'Erreur lors de la demande');
    }
  }

  // --- STATISTIQUES ADMIN ---
  static Future<Map<String, dynamic>> getAdminStats() async {
    final res = await http.get(Uri.parse('${Config.apiUrl}/admin/stats'),
        headers: await _headers());
    if (res.statusCode == 200) {
      return jsonDecode(utf8.decode(res.bodyBytes));
    }
    throw Exception('Erreur lors du chargement des statistiques');
  }
}
