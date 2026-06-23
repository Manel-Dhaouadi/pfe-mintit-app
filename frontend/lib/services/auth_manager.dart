import 'package:shared_preferences/shared_preferences.dart';

class AuthManager {
  static final AuthManager _instance = AuthManager._internal();

  factory AuthManager() => _instance;

  AuthManager._internal();

  // Variables pour stocker les informations d'authentification en mémoire
  String? _token;
  String? _userId;
  String? _userName;

  // Initialiser le gestionnaire d'authentification
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    _userId = prefs.getString('userId');
    _userName = prefs.getString('userName');
  }

  String? get token => _token;

  String? get userId => _userId;

  String? get userName => _userName;

  // Vérifier si l'utilisateur est authentifié
  bool get isAuthenticated => _token != null && _userId != null;

  // Définir les informations d'authentification
  Future<void> setAuthData(
    String token,
    String userId, {
    String? userName,
  }) async {
    _token = token;
    _userId = userId;
    _userName = userName;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('userId', userId);
    if (userName != null) {
      await prefs.setString('userName', userName);
    }
  }

  // Effacer les informations d'authentification
  Future<void> clearAuthData() async {
    _token = null;
    _userId = null;
    _userName = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('userName');
  }

  // Récupérer les informations d'authentification
  Future<bool> refreshAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    _userId = prefs.getString('userId');
    _userName = prefs.getString('userName');

    return isAuthenticated;
  }

  // Obtenir les headers pour les requêtes authentifiées
  Map<String, String> get authHeaders {
    if (!isAuthenticated) {
      return {'Content-Type': 'application/json'};
    }
    return {
      'Authorization': 'Bearer $_token',
      'Content-Type': 'application/json',
    };
  }
}
