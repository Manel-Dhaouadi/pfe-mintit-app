import 'package:dio/dio.dart';
import 'dart:developer' as developer;
import 'package:my_carrefour/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  final Dio dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      contentType: 'application/json',
    ),
  );

  // Utiliser l'adresse IP de votre ordinateur sur le réseau WiFi
  static const String baseUrl = "http://192.168.43.67:3000";

  // Récupérer le token depuis SharedPreferences
  Future<String?> _getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      return token;
    } catch (e) {
      developer.log('Erreur lors de la récupération du token: $e');
      return null;
    }
  }

  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      developer.log('Appel GET: $baseUrl$path');
      final token = await _getToken();

      final Response response = await dio.get(
        '$baseUrl$path',
        queryParameters: queryParameters,
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      developer.log('Réponse GET: ${response.statusCode}');
      return response;
    } catch (e) {
      developer.log('Erreur dans get: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> scanProduct(String barcode) async {
    try {
      developer.log('🔍 Scan du produit: $barcode');
      final response = await get('/products/barcode/$barcode');

      developer.log('📡 Réponse du scan: ${response.statusCode}');
      developer.log('📋 Données: ${response.data}');

      if (response.statusCode == 200) {
        return response.data;
      } else {
        developer.log('⚠️ Erreur: ${response.statusCode}');
        return {'found': false};
      }
    } catch (e) {
      developer.log('❌ Exception pendant le scan: $e');
      return {'found': false};
    }
  }

  Future<Response> getApi(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return get(path, queryParameters: queryParameters);
  }

  Future<Response> post(String path, {dynamic data}) async {
    try {
      developer.log('Appel POST: $baseUrl$path');
      final token = await _getToken();

      final Response response = await dio.post(
        '$baseUrl$path',
        data: data,
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      developer.log('Réponse POST: ${response.statusCode}');
      return response;
    } catch (e) {
      developer.log('Erreur dans post: $e');
      rethrow;
    }
  }

  Future<Response> postApi(String path, {dynamic data}) async {
    return post(path, data: data);
  }

  Future<Response> put(String path, {dynamic body}) async {
    try {
      developer.log('Appel PUT: $baseUrl$path');
      developer.log('Données: $body');
      final token = await _getToken();

      final Response response = await dio.put(
        '$baseUrl$path',
        data: body,
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      developer.log('Réponse PUT: ${response.statusCode}');
      return response;
    } catch (e) {
      developer.log('Erreur dans put: $e');
      rethrow;
    }
  }

  Future<Response> putApi(String path, {dynamic data}) async {
    return put(path, body: data);
  }

  Future<Response> delete(String path) async {
    try {
      developer.log('Appel DELETE: $baseUrl$path');
      final token = await _getToken();

      final Response response = await dio.delete(
        '$baseUrl$path',
        options: Options(
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      developer.log('Réponse DELETE: ${response.statusCode}');
      return response;
    } catch (e) {
      developer.log('Erreur dans delete: $e');
      rethrow;
    }
  }

  Future<Response> deleteApi(String path) async {
    return delete(path);
  }

  //  Inscription d'un nouvel utilisateur
  Future<bool> registerUser(User user) async {
    try {
      developer.log('📤 Données envoyées : ${user.toJson()}');

      final response = await dio.post('$baseUrl/users', data: user.toJson());

      if (response.statusCode == 200 || response.statusCode == 201) {
        developer.log('✅ Utilisateur créé avec succès');
        return true;
      } else {
        developer.log('⚠️ Erreur d\'inscription: ${response.statusCode}');
        developer.log('Détails de l\'erreur: ${response.data}');
        return false;
      }
    } on DioException catch (e) {
      // Gérer les erreurs de connexion et de serveur
      if (e.response != null) {
        developer.log('❌ Erreur serveur : ${e.response!.statusCode}');
        developer.log('Message détaillé : ${e.response!.data}');
      } else {
        developer.log('❌ Erreur de connexion : ${e.message}');
      }
      return false;
    } catch (e) {
      developer.log('❌ Exception pendant l\'inscription: $e');
      return false;
    }
  }

  // ✅ Authentification d'un utilisateur
  Future<Map<String, dynamic>?> authenticateUser(
    String email,
    String password,
  ) async {
    try {
      final response = await dio.post(
        '$baseUrl/users/login',
        data: {'email': email, 'password': password},
      );

      developer.log('🔁 Réponse de l\'API: ${response.data}');
      developer.log('📡 Code de statut: ${response.statusCode}');

      if (response.statusCode == 200 &&
          response.data != null &&
          response.data['token'] != null) {
        developer.log('✅ Authentification réussie');
        return response.data;
      } else {
        developer.log('⚠️ Token manquant ou réponse invalide');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        developer.log('❌ Erreur serveur : ${e.response!.statusCode}');
        developer.log('Message : ${e.response!.data}');
      } else {
        developer.log('❌ Erreur de connexion : ${e.message}');
      }
    } catch (e) {
      developer.log('❌ Exception générale : $e');
    }

    return null;
  }
}
