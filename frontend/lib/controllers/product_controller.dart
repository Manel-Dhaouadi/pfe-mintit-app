import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../services/api_service.dart';

// Contrôleur pour gérer les opérations liées aux produits via l'API.
class ProductController {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiService.baseUrl,
      connectTimeout: const Duration(seconds: 120),
      receiveTimeout: const Duration(seconds: 120),
      contentType: 'application/json',
    ),
  );

  // Récupère le token d'authentification depuis SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Configure les options de requête avec le token d'authentification.
  Options _getAuthOptions(String? token) {
    return Options(
      headers: token != null ? {'Authorization': 'Bearer $token'} : null,
    );
  }

  // Gestion centralisée des erreurs avec logging.
  void _handleError(String methodName, dynamic error, String errorMessage) {
    if (kDebugMode) {
      print('Erreur dans $methodName: $error');
    }
    throw Exception('$errorMessage: $error');
  }

  // Récupère tous les produits.
  Future<List<Product>> getProducts() async {
    try {
      final token = await _getToken();
      final response = await _dio.get(
        '/products',
        options: _getAuthOptions(token),
      );

      if (response.statusCode == 200) {
        return (response.data as List<dynamic>)
            .map((json) => Product.fromJson(json))
            .toList();
      }
      throw Exception(
        'Échec de la récupération des produits: ${response.statusCode}',
      );
    } catch (e) {
      _handleError('getProducts', e, 'Échec de la récupération des produits');
      return [];
    }
  }

  // Recherche des produits par requête.
  Future<List<Product>> searchProducts(String query) async {
    try {
      final token = await _getToken();
      final response = await _dio.get(
        '/products/search?q=$query',
        options: _getAuthOptions(token),
      );

      if (response.statusCode == 200) {
        return (response.data as List<dynamic>)
            .map((json) => Product.fromJson(json))
            .toList();
      }
      throw Exception(
        'Échec de la recherche de produits: ${response.statusCode}',
      );
    } catch (e) {
      _handleError('searchProducts', e, 'Échec de la recherche de produits');
      return [];
    }
  }

  // Récupère un produit par son ID.
  Future<Product> getProductById(String id) async {
    try {
      final token = await _getToken();
      final response = await _dio.get(
        '/products/$id',
        options: _getAuthOptions(token),
      );

      if (response.statusCode == 200) {
        return Product.fromJson(response.data);
      }
      throw Exception(
        'Échec de la récupération du produit: ${response.statusCode}',
      );
    } catch (e) {
      _handleError('getProductById', e, 'Échec de la récupération du produit');
      rethrow;
    }
  }

  // Ajoute un nouveau produit.
  Future<Product> addProduct(Product product) async {
    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('Authentification requise pour ajouter un produit');
      }

      if (kDebugMode) {
        print('Ajout du produit: ${product.toJson()}');
      }

      final response = await _dio.post(
        '/products',
        data: product.toJson(),
        options: _getAuthOptions(token),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return Product.fromJson(response.data);
      }
      throw Exception('Échec de l\'ajout du produit: ${response.statusCode}');
    } catch (e) {
      _handleError('addProduct', e, 'Échec de l\'ajout du produit');
      rethrow;
    }
  }

  // Met à jour un produit existant.
  Future<void> updateProduct(Product product) async {
    try {
      if (product.id == null || product.id!.isEmpty) {
        throw Exception('ID de produit manquant ou invalide');
      }

      final token = await _getToken();
      if (token == null) {
        throw Exception(
          'Authentification requise pour mettre à jour un produit',
        );
      }

      final productData = {...product.toJson()}..remove('id');
      final productId = product.id!;

      if (kDebugMode) {
        print('Mise à jour du produit ID: $productId avec $productData');
      }

      final response = await _dio.put(
        '/products/$productId',
        data: productData,
        options: _getAuthOptions(token),
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception(
          'Échec de la mise à jour du produit: ${response.statusCode}',
        );
      }
    } catch (e) {
      _handleError('updateProduct', e, 'Échec de la mise à jour du produit');
    }
  }

  // Supprime un produit par son ID.
  Future<void> deleteProduct(String id) async {
    try {
      if (id.isEmpty) {
        throw Exception('ID de produit invalide');
      }

      final token = await _getToken();
      if (token == null) {
        throw Exception('Authentification requise pour supprimer un produit');
      }

      if (kDebugMode) {
        print('Suppression du produit ID: $id');
      }

      final response = await _dio.delete(
        '/products/$id',
        options: _getAuthOptions(token),
      );

      if (![200, 202, 204].contains(response.statusCode)) {
        throw Exception(
          'Échec de la suppression du produit: ${response.statusCode}',
        );
      }
    } catch (e) {
      _handleError('deleteProduct', e, 'Échec de la suppression du produit');
    }
  }

  // Récupère un produit par son code-barres.
  Future<Product?> getProductByBarcode(String barcode) async {
    try {
      final token = await _getToken();
      final response = await _dio.get(
        '/products/barcode/$barcode',
        options: _getAuthOptions(token),
      );

      if (response.statusCode == 200) {
        return Product.fromJson(response.data);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur dans getProductByBarcode: $e');
      }
      return null;
    }
  }

  // Récupère les produits d'une catégorie spécifique.
  Future<List<Product>> getProductsByCategory(String categoryId) async {
    try {
      final token = await _getToken();
      final response = await _dio.get(
        '/products?filter={"where":{"categoryId":"$categoryId"}}',
        options: _getAuthOptions(token),
      );

      if (response.statusCode == 200) {
        return (response.data as List<dynamic>)
            .map((json) => Product.fromJson(json))
            .toList();
      }
      throw Exception(
        'Échec de la récupération des produits par catégorie: ${response.statusCode}',
      );
    } catch (e) {
      _handleError(
        'getProductsByCategory',
        e,
        'Échec de la récupération des produits par catégorie',
      );
      return [];
    }
  }
}
