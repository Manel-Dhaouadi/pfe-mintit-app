import 'package:my_carrefour/models/pick_item.dart';
import 'package:my_carrefour/services/api_service.dart';
import 'dart:developer' as developer;

class OrderService {
  final ApiService _apiService = ApiService();

  Future<List<dynamic>> getOrders() async {
    try {
      developer.log('Récupération des commandes...');
      final response = await _apiService.get('/orders');
      if (response.statusCode == 200) {
        developer.log('Commandes récupérées avec succès');
        return response.data['orders'];
      } else {
        developer.log(
          'Échec du chargement des commandes: ${response.statusCode}',
        );
        throw Exception('Échec du chargement des commandes');
      }
    } catch (e) {
      developer.log('Erreur lors de la récupération des commandes: $e');
      throw Exception('Erreur lors de la récupération des commandes: $e');
    }
  }

  List<PickItem> convertOrdersToPickItems(List<dynamic> orders) {
    List<PickItem> pickItems = [];

    try {
      for (var order in orders) {
        String orderId = order['order_id'];
        List<dynamic> products = order['products'];

        for (var product in products) {
          String compositeId = '${orderId}_${product['id']}';

          pickItems.add(
            PickItem(
              id: compositeId,
              productId: product['id'],
              name: product['name'] ?? 'Produit sans nom',
              barcode: product['barcode'] ?? '',
              quantity: product['quantity'] ?? 1,
              locationCode: product['locationCode'] ?? '',
              type: product['type'] ?? '',
              isPicked: product['isPicked'] ?? false,
              imageUrl: product['imageUrl'] ?? '',
              orderId: orderId,
            ),
          );
        }
      }

      developer.log('${pickItems.length} produits convertis');
    } catch (e) {
      developer.log(
        'Erreur lors de la conversion des commandes en PickItems: $e',
      );
    }

    return pickItems;
  }

  Future<void> updateProductStatus(
    String orderId,
    String productId,
    bool isPicked,
  ) async {
    try {
      developer.log(
        'Demande de mise à jour - Ordre: $orderId, Produit: $productId, isPicked: $isPicked',
      );
      final response = await _apiService.put(
        '/orders/$orderId/products/$productId',
        body: {'isPicked': isPicked},
      );

      if (response.statusCode != 200) {
        developer.log('Échec de la mise à jour: ${response.statusCode}');
        throw Exception('Échec de la mise à jour du statut');
      }

      developer.log('Mise à jour réussie');
    } catch (e) {
      developer.log('Erreur lors de la mise à jour du statut: $e');
      throw Exception('Erreur lors de la mise à jour du statut: $e');
    }
  }
}
