enum ProductType { liquid, solid, fragile }

class Product {
  final String? id; // ID MongoDB
  final String name;
  final String? description;
  final String? barcode;
  final String? imageUrl;
  final bool onPromotion;
  final double? promotionPrice;
  final int stock;
  final String? locationCode;
  final ProductType? type;
  final String? ingredients;

  Product({
    this.id,
    required this.name,
    this.description,
    this.barcode,
    this.imageUrl,
    this.onPromotion = false,
    this.promotionPrice,
    required this.stock,
    this.locationCode,
    this.type,
    this.ingredients,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    // Fonction pour gérer les champs qui peuvent être soit String soit Map
    String? parseStringField(dynamic value) {
      if (value == null) return null;
      if (value is String) return value;
      if (value is Map) return value.toString();
      return value.toString();
    }

    // Gérer l'ID MongoDB (qui peut être dans différents formats)
    String? parseId() {
      if (json['_id'] != null) {
        if (json['_id'] is Map && json['_id'].containsKey('\$oid')) {
          return json['_id']['\$oid'];
        }
        return json['_id'].toString();
      }
      if (json['id'] != null) {
        return json['id'].toString();
      }
      return null;
    }

    // Parse le type de produit
    ProductType? parseProductType() {
      final type = json['type']?.toString().toLowerCase();
      if (type == 'liquid') return ProductType.liquid;
      if (type == 'solid') return ProductType.solid;
      if (type == 'fragile') return ProductType.fragile;
      return null;
    }

    return Product(
      id: parseId(),
      name: json['name'] ?? '',
      description: parseStringField(json['description']),
      barcode: parseStringField(json['barcode']),
      imageUrl: parseStringField(json['imageUrl'] ?? json['image_url']),
      onPromotion: json['onPromotion'] ?? json['on_promotion'] ?? false,
      promotionPrice:
          json['promotionPrice'] != null
              ? double.tryParse(json['promotionPrice'].toString())
              : (json['promotion_price'] != null
                  ? double.tryParse(json['promotion_price'].toString())
                  : null),
      stock:
          json['stock'] != null
              ? int.tryParse(json['stock'].toString()) ?? 0
              : 0,
      locationCode: parseStringField(
        json['locationCode'] ?? json['location_code'],
      ),
      type: parseProductType(),
      ingredients: parseStringField(
        json['ingredients'] ?? json['ingredients_text'],
      ), // Ingredients parsing
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      if (id != null) '_id': id,
      'name': name,
      if (description != null) 'description': description,
      if (barcode != null) 'barcode': barcode,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
      'onPromotion': onPromotion,
      if (promotionPrice != null) 'promotionPrice': promotionPrice,
      'stock': stock,
      if (locationCode != null) 'locationCode': locationCode,
      if (type != null) 'type': type.toString().split('.').last,
      if (ingredients != null)
        'ingredients': ingredients, // Ingredients in JSON
    };

    return data;
  }

  // Méthodes utilitaires pour le module employé

  // Décompose le code de localisation pour affichage
  Map<String, String> getLocationDetails() {
    if (locationCode == null || locationCode!.isEmpty) {
      return {'display': 'Non défini'};
    }

    List<String> parts = locationCode!.split('-');
    if (parts.length >= 3) {
      String zone = parts[0];
      String rayon = parts[1];
      String coteGondole = parts[2];

      // Extraire le côté (G/D) et le numéro de gondole
      String cote = coteGondole.substring(0, 1);
      String gondole = coteGondole.substring(1);

      return {
        'zone': zone,
        'rayon': rayon,
        'cote': cote == 'G' ? 'Gauche' : 'Droit',
        'gondole': gondole,
        'display':
            'Zone $zone, Rayon $rayon, ${cote == 'G' ? 'Gauche' : 'Droit'} $gondole',
      };
    }
    return {'display': locationCode ?? 'Non défini'};
  }

  // Créer une copie modifiée du produit
  Product copyWith({
    String? id,
    String? name,
    String? description,
    String? barcode,
    String? imageUrl,
    bool? onPromotion,
    double? promotionPrice,
    int? stock,
    String? locationCode,
    ProductType? type,
    String? ingredients, // Ingredients in copyWith
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      barcode: barcode ?? this.barcode,
      imageUrl: imageUrl ?? this.imageUrl,
      onPromotion: onPromotion ?? this.onPromotion,
      promotionPrice: promotionPrice ?? this.promotionPrice,
      stock: stock ?? this.stock,
      locationCode: locationCode ?? this.locationCode,
      type: type ?? this.type,
      ingredients: ingredients ?? this.ingredients,
    );
  }
}
