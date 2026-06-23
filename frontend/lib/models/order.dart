class Order {
  final String orderId;
  final List<OrderProduct> products;
  bool isPicked;

  Order({required this.orderId, required this.products, this.isPicked = false});

  factory Order.fromJson(Map<String, dynamic> json) {
    try {
      return Order(
        orderId: json['order_id'],
        products:
            (json['products'] as List)
                .map((product) => OrderProduct.fromJson(product))
                .toList(),
        isPicked: json['isPicked'] ?? false,
      );
    } catch (e) {
      print('Erreur de conversion JSON vers Order: $e');
      print('JSON problématique: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'products': products.map((product) => product.toJson()).toList(),
      'isPicked': isPicked,
    };
  }
}

class OrderProduct {
  final String id;
  final String name;
  int quantity;
  final String type;
  bool isPicked;
  String locationCode;
  String barcode;
  String imageUrl;

  OrderProduct({
    required this.id,
    required this.name,
    required this.quantity,
    required this.type,
    this.isPicked = false,
    this.locationCode = '',
    this.barcode = '',
    this.imageUrl = '',
  });

  factory OrderProduct.fromJson(Map<String, dynamic> json) {
    try {
      return OrderProduct(
        id: json['id'],
        name: json['name'],
        quantity: json['quantity'],
        type: json['type'],
        isPicked: json['isPicked'] ?? false,
        locationCode: json['locationCode'] ?? '',
        barcode: json['barcode'] ?? '',
        imageUrl: json['imageUrl'] ?? '',
      );
    } catch (e) {
      print('Erreur de conversion JSON vers OrderProduct: $e');
      print('JSON problématique: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'type': type,
      'isPicked': isPicked,
      'locationCode': locationCode,
      'barcode': barcode,
      'imageUrl': imageUrl,
    };
  }
}
