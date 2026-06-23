import 'package:my_carrefour/models/pick_item.dart';
import 'package:my_carrefour/services/order_service.dart';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'dart:convert';

class PickerService {
  final OrderService _orderService = OrderService();

  // URL backend
  static const String baseUrl = "http://192.168.43.67:3000";

  Future<List<PickItem>> getPickItems() async {
    try {
      developer.log('🚀 Récupération des produits depuis le backend...');

      try {
        final orders = await _orderService.getOrders();
        final items = _orderService.convertOrdersToPickItems(orders);
        final unpickedItems = items.where((item) => !item.isPicked).toList();

        developer.log(
          '✅ ${unpickedItems.length} produits récupérés via OrderService',
        );

        // Vérification des données
        for (var item in unpickedItems) {
          developer.log(
            '📦 Produit: ${item.name} | Image: ${item.imageUrl.isNotEmpty ? "✅" : "❌"} | Code: ${item.barcode}',
          );
        }

        if (unpickedItems.isNotEmpty) {
          return unpickedItems;
        } else {
          developer.log(
            '⚠️ OrderService returned empty list, trying direct API call',
          );
          return await _getPickItemsDirectly();
        }
      } catch (orderServiceError) {
        developer.log(
          '⚠️ OrderService failed, trying direct API call: $orderServiceError',
        );

        return await _getPickItemsDirectly();
      }
    } catch (e) {
      developer.log('❌ Erreur dans getPickItems: $e');

      throw Exception('Impossible de récupérer les données du backend: $e');
    }
  }

  Future<List<PickItem>> _getPickItemsDirectly() async {
    try {
      developer.log(
        '🔗 Appel direct à l\'API backend pour récupérer mock-orders.ts...',
      );

      final response = await http
          .get(
            Uri.parse('$baseUrl/orders'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        developer.log(
          '✅ Données reçues du backend mock-orders.ts: ${data.length} commandes',
        );

        List<PickItem> items = [];

        for (var order in data) {
          final orderId = order['order_id'] ?? 'unknown_order';
          final products = order['products'] ?? [];

          for (var product in products) {
            final pickItem = PickItem(
              id: '${orderId}_${product['id']}',
              productId: product['id'] ?? '',
              orderId: orderId,
              name: product['name'] ?? 'Produit sans nom',
              barcode: product['barcode'] ?? '',
              quantity: product['quantity'] ?? 1,
              type: product['type'] ?? 'unknown',
              locationCode: product['locationCode'] ?? '',
              imageUrl: product['imageUrl'] ?? '',
              isPicked: product['isPicked'] ?? false,
            );

            items.add(pickItem);
            developer.log(
              '📦 Converti depuis mock-orders.ts: ${pickItem.name} | Image: ${pickItem.imageUrl.isNotEmpty ? "✅" : "❌"}',
            );
          }
        }

        final unpickedItems = items.where((item) => !item.isPicked).toList();
        developer.log(
          '✅ ${unpickedItems.length} produits non ramassés depuis mock-orders.ts',
        );

        return unpickedItems;
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      developer.log('❌ Erreur appel direct API: $e');
      throw Exception('Erreur lors de l\'appel à mock-orders.ts: $e');
    }
  }

  Future<void> updatePickStatus(String itemId, bool isPicked) async {
    try {
      developer.log('🔄 Mise à jour du statut pour item $itemId: $isPicked');

      final allParts = itemId.split('_');
      if (allParts.length < 2) {
        developer.log(
          '❌ Format d\'ID invalide: pas assez de parties dans l\'ID',
        );
        throw Exception(
          'Format d\'ID invalide: format attendu "orderId_productId"',
        );
      }

      String orderId;
      String productId;

      if (allParts.length == 2) {
        orderId = allParts[0];
        productId = allParts[1];
      } else {
        productId = allParts[allParts.length - 1];
        orderId = allParts.sublist(0, allParts.length - 1).join('_');
      }

      developer.log('🔍 ID décomposé - Ordre: $orderId, Produit: $productId');

      try {
        await _orderService.updateProductStatus(orderId, productId, isPicked);
        developer.log('✅ Statut mis à jour via OrderService');
      } catch (e) {
        developer.log('⚠️ OrderService failed, trying direct API call: $e');

        await _updatePickStatusDirectly(orderId, productId, isPicked);
        developer.log('✅ Statut mis à jour via API directe');
      }
    } catch (e) {
      developer.log('❌ Erreur dans updatePickStatus: $e');
      throw Exception('Erreur lors de la mise à jour du statut: $e');
    }
  }

  Future<void> _updatePickStatusDirectly(
    String orderId,
    String productId,
    bool isPicked,
  ) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/orders/$orderId/products/$productId'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode({'isPicked': isPicked}),
          )
          .timeout(Duration(seconds: 10));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      developer.log('❌ Erreur mise à jour directe: $e');
      throw Exception('Erreur lors de la mise à jour directe: $e');
    }
  }

  Future<List<String>> getProductTypes() async {
    try {
      final items = await getPickItems();
      final Set<String> types = items.map((item) => item.type).toSet();
      return types.toList();
    } catch (e) {
      developer.log('❌ Erreur dans getProductTypes: $e');
      throw Exception('Impossible de récupérer les types de produits: $e');
    }
  }

  List<PickItem> filterItemsByType(List<PickItem> items, String type) {
    if (type.isEmpty) return items;
    return items.where((item) => item.type == type).toList();
  }

  List<PickItem> sortItemsByLocation(List<PickItem> items) {
    items.sort((a, b) => a.locationCode.compareTo(b.locationCode));
    return items;
  }

  Future<Map<String, int>> getPickingStats() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/orders'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        int totalItems = 0;
        int pickedItems = 0;

        for (var order in data) {
          final products = order['products'] ?? [];
          for (var product in products) {
            totalItems++;
            if (product['isPicked'] == true) {
              pickedItems++;
            }
          }
        }

        return {
          'total': totalItems,
          'picked': pickedItems,
          'remaining': totalItems - pickedItems,
        };
      } else {
        throw Exception('HTTP ${response.statusCode}');
      }
    } catch (e) {
      developer.log('❌ Erreur dans getPickingStats: $e');
      throw Exception('Impossible de récupérer les statistiques: $e');
    }
  }

  Future<bool> testBackendConnection() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/orders'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(Duration(seconds: 5));

      developer.log('🔗 Test connexion backend: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      developer.log('❌ Backend non accessible: $e');
      return false;
    }
  }
}
