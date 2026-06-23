import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class ProductInfoService {
  // URL de base de l'API OpenFoodFacts
  static const String _baseUrl =
      'https://world.openfoodfacts.org/api/v2/product/';

  // Cache pour stocker les informations des produits avec une limite maximale
  static final Map<String, Map<String, String>> _productCache = {};
  static const int _cacheMaxSize = 100;

  static const Duration _timeoutDuration = Duration(seconds: 10);

  static Future<Map<String, String>> getProductInfoByBarcode(
    String barcode,
  ) async {
    if (_productCache.containsKey(barcode)) {
      return Map<String, String>.from(_productCache[barcode]!);
    }

    try {
      final response = await http
          .get(Uri.parse('$_baseUrl$barcode.json'))
          .timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1 && data['product'] != null) {
          final product = data['product'];
          // Récupérer les champs avec des valeurs par défaut si null
          final productInfo = {
            'name': product['product_name']?.toString() ?? 'Produit inconnu',
            'description':
                product['generic_name']?.toString() ?? 'Aucune description',
            'ingredients':
                product['ingredients_text']?.toString() ?? 'Inconnus',
            'brand': product['brands']?.toString() ?? 'Marque inconnue',
            'imageUrl': product['image_front_url']?.toString() ?? '',
          };

          // Mettre à jour le cache en respectant la limite de taille
          _updateCache(barcode, productInfo);
          return Map<String, String>.from(productInfo);
        } else {
          print('Produit non trouvé pour le code-barres: $barcode');
          final defaultInfo = {
            'name': 'Produit inconnu',
            'description': 'Aucune description',
            'ingredients': 'Inconnus',
            'brand': 'Marque inconnue',
            'imageUrl': '',
          };
          _updateCache(barcode, defaultInfo);
          return Map<String, String>.from(defaultInfo);
        }
      } else {
        print(
          'Erreur HTTP ${response.statusCode} pour le code-barres: $barcode',
        );
        final defaultInfo = {
          'name': 'Produit inconnu',
          'description': 'Aucune description',
          'ingredients': 'Inconnus',
          'brand': 'Marque inconnue',
          'imageUrl': '',
        };
        _updateCache(barcode, defaultInfo);
        return Map<String, String>.from(defaultInfo);
      }
    } catch (e) {
      print('Erreur lors de la récupération des infos pour $barcode: $e');
      final defaultInfo = {
        'name': 'Produit inconnu',
        'description': 'Aucune description',
        'ingredients': 'Inconnus',
        'brand': 'Marque inconnue',
        'imageUrl': '',
      };
      _updateCache(barcode, defaultInfo);
      return Map<String, String>.from(defaultInfo);
    }
  }

  // Méthode pour mettre à jour le cache avec gestion de la taille maximale
  static void _updateCache(String barcode, Map<String, String> productInfo) {
    if (_productCache.length >= _cacheMaxSize) {
      // Supprimer l'élément le plus ancien (FIFO)
      final firstKey = _productCache.keys.first;
      _productCache.remove(firstKey);
    }
    _productCache[barcode] = Map<String, String>.from(productInfo);
  }

  // Précharger les informations pour plusieurs codes-barres
  static Future<void> preloadProductInfo(List<String> barcodes) async {
    // Filtrer les barcodes déjà présents dans le cache
    final barcodesToFetch =
        barcodes
            .where((barcode) => !_productCache.containsKey(barcode))
            .toList();
    if (barcodesToFetch.isEmpty) return;

    // Exécuter les requêtes en parallèle avec une limite pour éviter de surcharger l'API
    final chunkSize = 10;
    for (var i = 0; i < barcodesToFetch.length; i += chunkSize) {
      final chunk = barcodesToFetch.sublist(
        i,
        i + chunkSize > barcodesToFetch.length
            ? barcodesToFetch.length
            : i + chunkSize,
      );
      await Future.wait(
        chunk.map((barcode) => getProductInfoByBarcode(barcode)),
      );
    }
  }

  // Vider le cache si nécessaire
  static void clearCache() {
    _productCache.clear();
    print('Cache vidé avec succès.');
  }
}
