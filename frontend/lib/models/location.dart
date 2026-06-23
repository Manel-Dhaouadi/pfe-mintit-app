import 'package:my_carrefour/models/product.dart';
import 'dart:developer' as developer;

// Classe pour représenter une localisation
class Location {
  final String zone;
  final String rayon;
  final String cote;
  final String gondole;

  Location({
    required this.zone,
    required this.rayon,
    required this.cote,
    required this.gondole,
  });

  // Méthode factory pour créer un Location à partir d'un code
  factory Location.fromCode(String locationCode) {
    developer.log('🔍 Création Location à partir du code: $locationCode');
    List<String> parts = locationCode.split('-');
    if (parts.length != 3) {
      developer.log(
        '⚠️ Format Z-NN-CN invalide, retour à la valeur par défaut',
      );
      return Location(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
    }

    String zone = parts[0].toUpperCase();
    String rayon = parts[1];
    String coteGondole = parts[2];

    String cote = coteGondole.substring(0, 1).toUpperCase();
    String gondole = coteGondole.substring(1);

    developer.log('✅ Location créée: $zone-$rayon-$cote$gondole');
    return Location(zone: zone, rayon: rayon, cote: cote, gondole: gondole);
  }

  // Propriété pour afficher une représentation lisible de l'emplacement
  String get displayName {
    String coteName = cote == 'G' ? 'Gauche' : 'Droit';
    return 'Zone $zone, Rayon $rayon, $coteName $gondole';
  }

  // Méthode pour obtenir les détails formatés (utilisée dans scanner_page.dart)
  Map<String, String> getLocationDetails() {
    String coteName = cote == 'G' ? 'Gauche' : 'Droit';
    return {
      'zone': zone,
      'rayon': rayon,
      'cote': coteName,
      'gondole': gondole,
      'display': 'Zone $zone, Rayon $rayon, $coteName $gondole',
    };
  }
}

// Alias pour maintenir la compatibilité existante
typedef StoreLocation = Location;

class LocationService {
  // Valider le format du code d'emplacement
  bool isValidLocationCode(String code) {
    // Accepte Z-NN-CN (par exemple, I-11-G3) ou EAN-13 (13 chiffres)
    RegExp znncnRegex = RegExp(r'^[A-Za-z]-\d{2}-[GD][1-5]$');
    RegExp ean13Regex = RegExp(r'^\d{13}$');
    bool isValid = znncnRegex.hasMatch(code) || ean13Regex.hasMatch(code);
    developer.log(
      '🔍 Validation code emplacement: $code -> ${isValid ? "Valide" : "Invalide"}',
    );
    return isValid;
  }

  // Parser un code d'emplacement en ses composants
  StoreLocation parseLocationCode(String code) {
    developer.log('🔍 Parsing du code d\'emplacement: $code');

    // Gérer les codes EAN-13 (13 chiffres)
    if (code.length == 13 && RegExp(r'^\d+$').hasMatch(code)) {
      try {
        // Valider le checksum EAN-13
        int sum = 0;
        for (int i = 0; i < 12; i++) {
          int digit = int.parse(code[i]);
          sum += (i % 2 == 0) ? digit : digit * 3;
        }
        int checksum = (10 - (sum % 10)) % 10;
        if (checksum != int.parse(code[12])) {
          developer.log('❌ Checksum EAN-13 invalide: $code');
          return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
        }

        // Extraire les composants
        String prefix = code.substring(0, 3);
        String zoneDigits = code.substring(3, 5);
        String rayon = code.substring(5, 7);
        String coteDigit = code.substring(7, 8);
        String gondole = code.substring(8, 9);
        String filler = code.substring(9, 12);

        developer.log(
          '🔍 Composants EAN-13: Préfixe=$prefix, Zone=$zoneDigits, Rayon=$rayon, Côté=$coteDigit, Gondole=$gondole, Filler=$filler',
        );

        // Valider le préfixe
        if (prefix != '123' && prefix != '000') {
          developer.log(
            '⚠️ Préfixe invalide: $prefix, retour à la valeur par défaut',
          );
          return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
        }

        // Décoder la zone (01-26 -> A-Z)
        int zoneNum = int.parse(zoneDigits);
        if (zoneNum < 1 || zoneNum > 26) {
          developer.log('⚠️ Zone hors plage: $zoneNum, correction à 1');
          zoneNum = 1;
        }
        String zone = String.fromCharCode(64 + zoneNum);

        // Valider le rayon (01-99)
        int rayonNum = int.parse(rayon);
        if (rayonNum < 1 || rayonNum > 99) {
          developer.log('⚠️ Rayon hors plage: $rayonNum, correction à 1');
          rayonNum = 1;
        }
        rayon = rayonNum.toString().padLeft(2, '0');

        // Décoder le côté (1 -> G, 2 -> D)
        String cote =
            coteDigit == '1'
                ? 'G'
                : coteDigit == '2'
                ? 'D'
                : 'G';
        if (coteDigit != '1' && coteDigit != '2') {
          developer.log('⚠️ Côté invalide: $coteDigit, utilisation de G');
        }

        // Valider la gondole (1-5)
        int gondoleNum = int.parse(gondole);
        if (gondoleNum < 1 || gondoleNum > 5) {
          developer.log('⚠️ Gondole hors plage: $gondoleNum, correction à 1');
          gondoleNum = 1;
        }

        // Valider le filler
        if (filler != '000') {
          developer.log('⚠️ Filler invalide: $filler, ignoré');
        }

        developer.log('✅ EAN-13 parsé: $code -> $zone-$rayon-$cote$gondoleNum');
        return StoreLocation(
          zone: zone,
          rayon: rayon,
          cote: cote,
          gondole: gondoleNum.toString(),
        );
      } catch (e) {
        developer.log('❌ Erreur lors du parsing EAN-13: $e');
        return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
      }
    }

    // Gérer les codes Z-NN-CN
    if (!isValidLocationCode(code)) {
      developer.log('❌ Format invalide: $code, retour à la valeur par défaut');
      return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
    }

    List<String> parts = code.split('-');
    if (parts.length != 3) {
      developer.log(
        '❌ Format Z-NN-CN invalide: $code, retour à la valeur par défaut',
      );
      return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
    }

    String zone = parts[0].toUpperCase();
    String rayon = parts[1];
    String coteGondole = parts[2];
    String cote = coteGondole.substring(0, 1).toUpperCase();
    String gondole = coteGondole.substring(1);

    developer.log('✅ Z-NN-CN parsé: $code -> $zone-$rayon-$cote$gondole');
    return StoreLocation(
      zone: zone,
      rayon: rayon,
      cote: cote,
      gondole: gondole,
    );
  }

  // Formater les composants en code d'emplacement
  String formatLocationCode(
    String zone,
    String rayon,
    String cote,
    String gondole,
  ) {
    String formattedRayon = rayon.padLeft(2, '0');
    zone = zone.toUpperCase();
    cote = cote.toUpperCase() == 'G' ? 'G' : 'D';
    String formattedCode = '$zone-$formattedRayon-$cote$gondole';
    developer.log('📝 Code formaté: $formattedCode');
    return formattedCode;
  }

  // Convertir un code d'emplacement en coordonnées
  Map<String, double> locationToCoordinates(String locationCode) {
    final location = parseLocationCode(locationCode);
    Map<String, double> zoneBaseX = {
      'A': 10.0,
      'B': 30.0,
      'C': 50.0,
      'D': 70.0,
      'E': 90.0,
      'F': 110.0,
    };

    double baseX = zoneBaseX[location.zone] ?? 0.0;
    double y = (double.tryParse(location.rayon) ?? 0.0) * 5.0;
    double gondoleOffset = double.tryParse(location.gondole) ?? 0.0;

    if (location.cote == 'G') {
      baseX -= gondoleOffset * 2;
    } else {
      baseX += gondoleOffset * 2;
    }

    developer.log('📍 Coordonnées: $locationCode -> x=$baseX, y=$y');
    return {'x': baseX, 'y': y};
  }

  // Vérifier si l'emplacement est valide pour un produit
  Map<String, dynamic> isValidPlacementForProduct(
    String locationCode,
    Product product,
  ) {
    final location = parseLocationCode(locationCode);
    int gondoleNum = int.tryParse(location.gondole) ?? 0;

    if (product.type == ProductType.fragile) {
      if (gondoleNum > 2 || location.zone == 'E' || location.zone == 'D') {
        developer.log('❌ Placement invalide pour fragile: $locationCode');
        return {
          'isValid': false,
          'message':
              'Les produits fragiles doivent être sur les gondoles 1-2 et éviter les zones E et D.',
        };
      }
    }

    if (product.type == ProductType.liquid) {
      if (gondoleNum > 3 || (location.zone != 'B' && location.zone != 'F')) {
        developer.log('❌ Placement invalide pour liquide: $locationCode');
        return {
          'isValid': false,
          'message':
              'Les produits liquides doivent être sur les gondoles 1-3 dans les zones B ou F.',
        };
      }
    }

    developer.log('✅ Placement valide: $locationCode');
    return {
      'isValid': true,
      'message': 'Emplacement approprié pour ce produit.',
    };
  }

  // Convertir un ancien format d'emplacement
  String convertLegacyLocationCode(String legacyCode) {
    try {
      List<String> parts = legacyCode.split('-');
      if (parts.length != 3) {
        developer.log('❌ Format legacy invalide: $legacyCode');
        return legacyCode;
      }

      String zone = parts[0].substring(0, 1).toUpperCase();
      String rayon = parts[1].substring(1);
      String cote = parts[2].substring(0, 1).toUpperCase() == 'G' ? 'G' : 'D';
      String gondole = parts[2].substring(1);

      String converted = formatLocationCode(zone, rayon, cote, gondole);
      developer.log('✅ Conversion legacy: $legacyCode -> $converted');
      return converted;
    } catch (e) {
      developer.log('❌ Erreur conversion legacy: $e');
      return legacyCode;
    }
  }

  saveProductLocation(String? id, String s) {}
}
