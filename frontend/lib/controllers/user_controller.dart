import 'dart:convert';
import 'package:my_carrefour/models/user.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_carrefour/services/auth_storage.dart';

class UserController {
  final String apiBaseUrl = 'http://192.168.43.67:3000';

  // Récupérer le token pour les requêtes authentifiées
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Enregistrer un nouvel utilisateur
  Future<bool> register(User user) async {
    try {
      // Utiliser le rôle fourni par l'utilisateur sans surcharge
      final userJson = user.toJson();

      print(
        'Tentative d\'inscription pour ${user.email} avec les données: ${jsonEncode(userJson)}',
      );

      final response = await http.post(
        Uri.parse('$apiBaseUrl/users/register'),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
        body: jsonEncode(userJson),
      );

      print('Code de statut: ${response.statusCode}');
      print('Réponse: ${response.body}');

      // Accepter 200 ou 201 pour la création
      if (response.statusCode == 200 || response.statusCode == 201) {
        final prefs = await SharedPreferences.getInstance();
        final userData = jsonDecode(response.body);
        await prefs.setString(
          'userRole',
          userData['role'],
        ); // Stocker le rôle retourné
        return true;
      }
      return false;
    } catch (e, stackTrace) {
      print('Exception dans register: $e');
      print('Stack trace: $stackTrace');
      return false;
    }
  }

  // Connexion utilisateur avec email ou matricule
  Future<Map<String, dynamic>?> login(
    String identifier,
    String password,
  ) async {
    print(
      'Tentative de connexion à $apiBaseUrl/users/login avec identifiant: $identifier',
    );

    try {
      final response = await http.post(
        Uri.parse('$apiBaseUrl/users/login'),
        headers: {'Content-Type': 'application/json; charset=utf-8'},
        body: jsonEncode({'identifier': identifier, 'password': password}),
      );

      print('Code de statut: ${response.statusCode}');
      print('Réponse: ${response.body}');

      if (response.statusCode == 200) {
        Map<String, dynamic> data = jsonDecode(response.body);

        // Sauvegarder dans SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token']);
        await prefs.setString('userId', data['user']['id']);
        if (data['user']['firstname'] != null) {
          await prefs.setString(
            'userName',
            '${data['user']['firstname']} ${data['user']['lastname']}',
          );
        }
        // Sauvegarder le rôle
        if (data['user']['role'] != null) {
          await prefs.setString('userRole', data['user']['role']);
        }

        // Sauvegarder aussi dans le stockage local
        await AuthStorage().saveAuthData(
          data['token'],
          data['user']['id'],
          userName:
              data['user']['firstname'] != null
                  ? '${data['user']['firstname']} ${data['user']['lastname']}'
                  : null,
        );

        return data;
      } else {
        print('Échec de connexion: ${response.body}');
        return null;
      }
    } catch (e, stackTrace) {
      print('Exception dans login: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Déconnexion utilisateur
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('userName');
    await prefs.remove('userRole');

    // Effacer aussi du stockage local
    await AuthStorage().clearAuthData();
  }

  // Récupérer tous les utilisateurs (accès admin)
  Future<List<User>> getUsers() async {
    final token = await _getToken();

    if (token == null) {
      throw Exception('Non authentifié');
    }

    final response = await http.get(
      Uri.parse('$apiBaseUrl/users'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((item) => User.fromJson(item)).toList();
    } else {
      throw Exception(
        'Échec de la récupération des utilisateurs: ${response.statusCode}',
      );
    }
  }

  // Récupérer un utilisateur par son ID
  Future<User> getUserById(String id) async {
    final token = await _getToken();

    if (token == null) {
      throw Exception('Non authentifié');
    }

    final response = await http.get(
      Uri.parse('$apiBaseUrl/users/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return User.fromJson(jsonDecode(response.body));
    } else {
      throw Exception(
        'Échec de la récupération de l\'utilisateur: ${response.statusCode}',
      );
    }
  }

  // Ajouter un nouvel utilisateur (par admin)
  Future<User> addUser(User user) async {
    final token = await _getToken();

    if (token == null) {
      throw Exception('Non authentifié');
    }

    // Utiliser le rôle fourni sans surcharge (sauf si admin spécifie)
    final userJson = user.toJson();

    final response = await http.post(
      Uri.parse('$apiBaseUrl/users/register'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(userJson),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return User.fromJson(jsonDecode(response.body));
    } else {
      throw Exception(
        'Échec de l\'ajout de l\'utilisateur: ${response.statusCode}',
      );
    }
  }

  // Mettre à jour un utilisateur
  Future<void> updateUser(String id, User user) async {
    final token = await _getToken();

    if (token == null) {
      throw Exception('Non authentifié');
    }

    final response = await http.patch(
      Uri.parse('$apiBaseUrl/users/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(user.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Échec de la mise à jour de l\'utilisateur: ${response.statusCode}',
      );
    }
  }

  // Supprimer un utilisateur
  Future<void> deleteUser(String id) async {
    final token = await _getToken();

    if (token == null) {
      throw Exception('Non authentifié');
    }

    final response = await http.delete(
      Uri.parse('$apiBaseUrl/users/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Échec de la suppression de l\'utilisateur: ${response.statusCode}',
      );
    }
  }
}
