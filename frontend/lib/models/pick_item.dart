class PickItem {
  final String id;
  final String productId;
  final String name;
  final String barcode;
  final String locationCode;
  final int quantity;
  final bool isPicked;
  final String imageUrl;
  final String orderId;
  final String type;

  PickItem({
    required this.id,
    required this.productId,
    required this.name,
    this.barcode = '',
    this.locationCode = '',
    this.quantity = 1,
    this.isPicked = false,
    this.imageUrl = '',
    this.orderId = '',
    this.type = '',
  });

  factory PickItem.fromJson(Map<String, dynamic> json) {
    // Extraire l'ID du produit et l'ID de commande si nécessaire
    String itemId = json['id'] ?? '';
    String productId = json['productId'] ?? '';
    String orderId = json['order_id'] ?? '';

    if (productId.isEmpty && itemId.contains('_')) {
      final parts = itemId.split('_');
      if (parts.length == 2) {
        orderId = parts[0];
        productId = parts[1];
      }
    }

    return PickItem(
      id: itemId,
      productId: productId,
      name: json['name'] ?? 'Produit sans nom',
      barcode: json['barcode'] ?? '',
      locationCode: json['locationCode'] ?? '',
      quantity: json['quantity'] ?? 1,
      isPicked: json['isPicked'] ?? false,
      imageUrl: json['imageUrl'] ?? '',
      orderId: orderId,
      type: json['type'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'name': name,
      'barcode': barcode,
      'locationCode': locationCode,
      'quantity': quantity,
      'isPicked': isPicked,
      'imageUrl': imageUrl,
      'orderId': orderId,
      'type': type,
    };
  }

  // Méthode copyWith corrigée sans les paramètres manquants (ingredients et brand)
  PickItem copyWith({
    String? id,
    String? productId,
    String? name,
    String? barcode,
    String? locationCode,
    int? quantity,
    bool? isPicked,
    String? imageUrl,
    String? orderId,
    String? type,
  }) {
    return PickItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      locationCode: locationCode ?? this.locationCode,
      quantity: quantity ?? this.quantity,
      isPicked: isPicked ?? this.isPicked,
      imageUrl: imageUrl ?? this.imageUrl,
      orderId: orderId ?? this.orderId,
      type: type ?? this.type,
    );
  }
}
