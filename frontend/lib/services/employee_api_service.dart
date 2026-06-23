import 'dart:convert';
import 'package:my_carrefour/models/location.dart';
import 'package:my_carrefour/models/product.dart';
import 'package:my_carrefour/models/order.dart';
import 'package:http/http.dart' as http;
import 'package:my_carrefour/controllers/product_controller.dart';
import 'dart:developer' as developer;

// API Service class for making HTTP requests
class ApiService {
  static const String baseUrl = "http://192.168.43.67:3000";

  /// [endpoint] The API endpoint (e.g., '/products').
  /// [queryParameters] Optional query parameters for the request.
  Future<dynamic> getApi(
    String endpoint, {
    Map<String, String>? queryParameters,
  }) async {
    final uri = Uri.parse(
      '$baseUrl$endpoint',
    ).replace(queryParameters: queryParameters);
    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Failed to load data: ${response.statusCode} - ${response.reasonPhrase}',
        );
      }
    } catch (e) {
      developer.log('❌ GET request failed for $endpoint: $e');
      throw Exception('Error during GET request: $e');
    }
  }

  /// [endpoint] The API endpoint (e.g., '/products/$id').
  /// [data] The data to send in the request body.

  Future<dynamic> putApi(
    String endpoint, {
    required Map<String, dynamic> data,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    try {
      final response = await http.put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 204) {
        return {};
      } else {
        throw Exception(
          'Failed to update data: ${response.statusCode} - ${response.reasonPhrase}',
        );
      }
    } catch (e) {
      developer.log('❌ PUT request failed for $endpoint: $e');
      throw Exception('Error during PUT request: $e');
    }
  }

  /// [endpoint] The API endpoint (e.g., '/pointages').
  /// [data] The data to send in the request body.
  Future<dynamic> postApi(
    String endpoint, {
    required Map<String, dynamic> data,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Failed to post data: ${response.statusCode} - ${response.reasonPhrase}',
        );
      }
    } catch (e) {
      developer.log('❌ POST request failed for $endpoint: $e');
      throw Exception('Error during POST request: $e');
    }
  }
}

class EmployeeApiService {
  final ApiService _apiService = ApiService();
  final LocationService _locationService = LocationService();
  final ProductController _productController = ProductController();

  String get baseUrl => ApiService.baseUrl;

  /// [locationCode] The raw location code.
  Future<String> _formatAndValidateLocationCode(String locationCode) async {
    String formattedLocationCode = locationCode;
    if (locationCode.length == 13 && RegExp(r'^\d+$').hasMatch(locationCode)) {
      final location = _locationService.parseLocationCode(locationCode);
      formattedLocationCode = _locationService.formatLocationCode(
        location.zone,
        location.rayon,
        location.cote,
        location.gondole,
      );
      developer.log(
        '🔄 Converted EAN-13: $locationCode -> $formattedLocationCode',
      );
    }

    if (!_locationService.isValidLocationCode(formattedLocationCode)) {
      developer.log('❌ Invalid location code format: $formattedLocationCode');
      throw Exception('Invalid location code format: $formattedLocationCode');
    }

    return formattedLocationCode;
  }

  /// Returns a list of [Product]. Throws an exception on failure.
  Future<List<Product>> getProducts() async {
    try {
      final products = await _productController.getProducts();
      developer.log('✅ Retrieved ${products.length} products');
      return products;
    } catch (e) {
      developer.log('❌ Error fetching products: $e');
      throw Exception('Error fetching products: $e');
    }
  }

  /// [barcode] The product's barcode.
  /// Returns a [Product] or null if not found. Throws an exception on network error.
  Future<Product?> getProductByBarcode(String barcode) async {
    try {
      final response = await _apiService.getApi('/products/$barcode');
      developer.log('✅ Product found for barcode $barcode: $response');
      return Product.fromJson(response);
    } catch (e) {
      developer.log('⚠️ Product not found or error for barcode $barcode: $e');
      return null;
    }
  }

  /// [barcode] The product's barcode.
  Future<Map<String, dynamic>> getProductInfoByBarcode(String barcode) async {
    try {
      final response = await _apiService.getApi('/products/info/$barcode');
      developer.log('✅ Product info retrieved for barcode $barcode: $response');
      return Map<String, dynamic>.from(response);
    } catch (e) {
      developer.log('❌ Error fetching product info for barcode $barcode: $e');
      throw Exception('Error fetching product info: $e');
    }
  }

  /// [productId] The product ID.
  /// [locationCode] The location code.
  Future<bool> updateProductLocation(
    String productId,
    String locationCode,
  ) async {
    try {
      final formattedLocationCode = await _formatAndValidateLocationCode(
        locationCode,
      );
      final coordinates = _locationService.locationToCoordinates(
        formattedLocationCode,
      );

      await _apiService.putApi(
        '/products/$productId',
        data: {
          'locationCode': formattedLocationCode,
          'coordinates': coordinates,
        },
      );

      developer.log('✅ Updated location for product $productId');
      return true;
    } catch (e) {
      developer.log('❌ Error updating location for product $productId: $e');
      throw Exception('Error updating product location: $e');
    }
  }

  /// [barcode] The product's barcode.
  /// [locationCode] The location code.
  /// [product] Optional product details to update (e.g., name, type, stock).
  Future<Map<String, dynamic>> updateProductLocationByBarcode(
    String barcode,
    String locationCode,
    Product? product,
  ) async {
    try {
      developer.log('⏳ Updating product with barcode: $barcode');
      final formattedLocationCode = await _formatAndValidateLocationCode(
        locationCode,
      );

      Map<String, dynamic> updateData = {
        'barcode': barcode,
        'locationCode': formattedLocationCode,
      };

      if (product != null) {
        if (product.type != null) {
          updateData['type'] = product.type.toString().split('.').last;
        }
        updateData['name'] = product.name;
        updateData['stock'] = product.stock;
        if (product.description != null)
          updateData['description'] = product.description;
        if (product.imageUrl != null) updateData['imageUrl'] = product.imageUrl;
      }

      developer.log('📊 Calling API: $baseUrl/products/location');
      final response = await _apiService.putApi(
        '/products/location',
        data: updateData,
      );

      developer.log('✅ Product updated successfully for barcode $barcode');
      return {
        'success': true,
        'message': response['message'] ?? 'Product updated successfully',
      };
    } catch (e) {
      developer.log('❌ Error updating product with barcode $barcode: $e');
      return {'success': false, 'message': 'Error updating product: $e'};
    }
  }

  /// Returns a list of [Order]. Throws an exception on failure.
  Future<List<Order>> getPendingOrders() async {
    try {
      final response = await _apiService.getApi(
        '/orders',
        queryParameters: {'status': 'pending'},
      );

      List<dynamic> data = response;
      developer.log('✅ Retrieved ${data.length} pending orders');
      return data.map((json) => Order.fromJson(json)).toList();
    } catch (e) {
      developer.log('❌ Error fetching pending orders: $e');
      throw Exception('Error fetching pending orders: $e');
    }
  }

  /// [orderId] The order ID.
  /// [status] The new status.
  /// Returns true if the update is successful, throws an exception on failure.
  Future<bool> updateOrderStatus(String orderId, String status) async {
    try {
      await _apiService.putApi('/orders/$orderId', data: {'status': status});
      developer.log('✅ Updated status for order $orderId to $status');
      return true;
    } catch (e) {
      developer.log('❌ Error updating order $orderId status: $e');
      throw Exception('Error updating order status: $e');
    }
  }

  /// [orderId] The order ID.
  /// [productId] The product ID.
  /// [pickedQuantity] The picked quantity.
  /// [isPicked] Whether the item is picked.
  /// Returns true if the update is successful, throws an exception on failure.
  Future<bool> updateOrderItem(
    String orderId,
    String productId,
    int pickedQuantity,
    bool isPicked,
  ) async {
    try {
      await _apiService.putApi(
        '/orders/$orderId/items',
        data: {
          'productId': productId,
          'pickedQuantity': pickedQuantity,
          'isPicked': isPicked,
        },
      );
      developer.log('✅ Updated item for order $orderId, product $productId');
      return true;
    } catch (e) {
      developer.log('❌ Error updating order item for order $orderId: $e');
      throw Exception('Error updating order item: $e');
    }
  }

  /// [orderId] The order ID.
  /// Returns an [Order] or null if not found. Throws an exception on network error.
  Future<Order?> getOrderById(String orderId) async {
    try {
      final response = await _apiService.getApi('/orders/$orderId');
      developer.log('✅ Retrieved order $orderId');
      return Order.fromJson(response);
    } catch (e) {
      developer.log('⚠️ Order $orderId not found or error: $e');
      return null;
    }
  }

  /// [orderId] The order ID.
  /// [itemId] The item ID.
  /// [updates] The fields to update.
  /// Returns true if the update is successful, throws an exception on failure.
  Future<bool> updateOrderItemWithMap(
    String orderId,
    String itemId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _apiService.putApi('/orders/$orderId/items/$itemId', data: updates);
      developer.log('✅ Updated item $itemId for order $orderId');
      return true;
    } catch (e) {
      developer.log('❌ Error updating item $itemId for order $orderId: $e');
      throw Exception('Error updating order item: $e');
    }
  }

  /// [orderId] The order ID.
  /// [status] The new status.
  /// [comments] Optional comments.
  Future<bool> updateOrderStatusWithComments(
    String orderId,
    String status, {
    String? comments,
  }) async {
    try {
      final Map<String, dynamic> data = {'status': status};
      if (comments != null && comments.isNotEmpty) {
        data['comments'] = comments;
      }
      await _apiService.putApi('/orders/$orderId', data: data);
      developer.log('✅ Updated status for order $orderId with comments');
      return true;
    } catch (e) {
      developer.log('❌ Error updating order $orderId status with comments: $e');
      throw Exception('Error updating order status: $e');
    }
  }

  /// [orderId] The order ID.
  /// Returns an [Order]. Throws an exception on failure.
  Future<Order> getOrderDetails(String orderId) async {
    try {
      final response = await _apiService.getApi('/orders/$orderId');
      developer.log('✅ Retrieved details for order $orderId');
      return Order.fromJson(response);
    } catch (e) {
      developer.log('❌ Error fetching details for order $orderId: $e');
      throw Exception('Error fetching order details: $e');
    }
  }

  /// [itemId] The item ID.
  /// Throws an exception on failure.
  Future<void> startPointage(String itemId) async {
    try {
      await _apiService.postApi(
        '/pointages',
        data: {'startTime': DateTime.now().toIso8601String(), 'itemId': itemId},
      );
      developer.log('✅ Started pointage for item $itemId');
    } catch (e) {
      developer.log('❌ Error starting pointage for item $itemId: $e');
      throw Exception('Error starting pointage: $e');
    }
  }

  /// [pointageId] The pointage ID.
  /// Throws an exception on failure.
  Future<void> endPointage(String pointageId) async {
    try {
      await _apiService.postApi(
        '/pointages/$pointageId/end',
        data: {'endTime': DateTime.now().toIso8601String()},
      );
      developer.log('✅ Ended pointage $pointageId');
    } catch (e) {
      developer.log('❌ Error ending pointage $pointageId: $e');
      throw Exception('Error ending pointage: $e');
    }
  }
}
