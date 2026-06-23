import 'package:my_carrefour/models/product.dart';
import 'package:my_carrefour/models/location.dart';

class LocationService {
  bool isValidLocationCode(String code) {
    // Format attendu pour Z-NN-CN: Z est une lettre, NN est un nombre à 2 chiffres, C est G ou D, N est 1-5
    RegExp regex = RegExp(r'^[A-Za-z]-\d{2}-[GD][1-5]$');
    // Format attendu pour EAN-13: 13 chiffres
    RegExp ean13Regex = RegExp(r'^\d{13}$');

    bool isValid = regex.hasMatch(code) || ean13Regex.hasMatch(code);
    print(
      '🔍 Validation code emplacement: $code -> ${isValid ? "Valide" : "Invalide"}',
    );
    return isValid;
  }

  // Parser un code d'emplacement en ses composants
  StoreLocation parseLocationCode(String code) {
    // Vérifier si le code est au format EAN-13 (13 chiffres)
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
          print('❌ Checksum EAN-13 invalide pour: $code');
          throw FormatException('Checksum EAN-13 invalide');
        }

        // Extraire les composants
        String prefix = code.substring(0, 3);
        if (prefix != '123' && prefix != '000') {
          print('❌ Préfixe EAN-13 invalide: $prefix (attendu: 123 ou 000)');
          throw FormatException('Préfixe EAN-13 invalide');
        }

        // Zone: chiffres 4-5 (01-26 -> A-Z)
        String zoneNum = code.substring(3, 5);
        int zoneInt = int.parse(zoneNum);
        if (zoneInt < 1 || zoneInt > 26) {
          print('❌ Zone invalide: $zoneNum (doit être entre 01 et 26)');
          throw FormatException('Numéro de zone invalide');
        }
        String zone = String.fromCharCode(64 + zoneInt); // 1=A, 2=B, ..., 26=Z

        // Rayon: chiffres 6-7 (01-99)
        String rayon = code.substring(5, 7);
        int rayonInt = int.parse(rayon);
        if (rayonInt < 1 || rayonInt > 99) {
          print('❌ Rayon invalide: $rayon (doit être entre 01 et 99)');
          throw FormatException('Numéro de rayon invalide');
        }
        rayon = rayonInt.toString().padLeft(2, '0');

        // Côté: chiffre 8 (1=G, 2=D)
        String coteNum = code.substring(7, 8);
        String cote =
            coteNum == '1'
                ? 'G'
                : coteNum == '2'
                ? 'D'
                : '';
        if (cote.isEmpty) {
          print('❌ Côté invalide: $coteNum (doit être 1 ou 2)');
          throw FormatException('Côté invalide');
        }

        // Gondole: chiffre 9 (1-5)
        String gondole = code.substring(8, 9);
        int gondoleInt = int.parse(gondole);
        if (gondoleInt < 1 || gondoleInt > 5) {
          print('❌ Gondole invalide: $gondole (doit être entre 1 et 5)');
          throw FormatException('Numéro de gondole invalide');
        }

        // Vérifier les chiffres de remplissage (10-12)
        String filler = code.substring(9, 12);
        if (filler != '000') {
          print('❌ Chiffres de remplissage invalides: $filler (attendu: 000)');
          throw FormatException('Chiffres de remplissage invalides');
        }

        print(
          '✅ Code EAN-13 parsé: $code -> Zone: $zone, Rayon: $rayon, Côté: $cote, Gondole: $gondole',
        );
        return StoreLocation(
          zone: zone,
          rayon: rayon,
          cote: cote,
          gondole: gondole,
        );
      } catch (e) {
        print('❌ Erreur lors du parsing EAN-13: $e');
        // En cas d'erreur, retourner une localisation par défaut
        return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
      }
    }

    // Gestion du format Z-NN-CN
    if (!isValidLocationCode(code)) {
      print('❌ Format de code invalide: $code');
      return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
    }

    List<String> parts = code.split('-');
    if (parts.length != 3) {
      print('❌ Format Z-NN-CN invalide: $code');
      return StoreLocation(zone: 'A', rayon: '01', cote: 'G', gondole: '1');
    }

    String zone = parts[0].toUpperCase();
    String rayon = parts[1];
    String coteGondole = parts[2];

    String cote = coteGondole.substring(0, 1).toUpperCase();
    String gondole = coteGondole.substring(1);

    print(
      '✅ Code Z-NN-CN parsé: $code -> Zone: $zone, Rayon: $rayon, Côté: $cote, Gondole: $gondole',
    );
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
    // Assurer que le rayon est formaté sur 2 chiffres
    String formattedRayon = rayon.padLeft(2, '0');
    // Valider et formater la zone et le côté
    zone = zone.toUpperCase();
    cote = cote.toUpperCase() == 'G' ? 'G' : 'D';
    String formattedCode = '$zone-$formattedRayon-$cote$gondole';
    print('📝 Code de localisation formaté: $formattedCode');
    return formattedCode;
  }

  // Convertir un code d'emplacement en coordonnées
  Map<String, double> locationToCoordinates(String locationCode) {
    final location = parseLocationCode(locationCode);

    // Valeurs de base pour les zones
    Map<String, double> zoneBaseX = {
      'A': 10.0,
      'B': 30.0,
      'C': 50.0,
      'D': 70.0,
      'E': 90.0,
      'F': 110.0,
    };

    // Obtenir la valeur de base X pour la zone ou une valeur par défaut
    double baseX = zoneBaseX[location.zone] ?? 0.0;

    // Calculer Y à partir du numéro de rayon
    double y = (double.tryParse(location.rayon) ?? 0.0) * 5.0;

    // Ajuster X en fonction du côté (G/D) et de la gondole
    double gondoleOffset = double.tryParse(location.gondole) ?? 0.0;

    // Gauche = -offset, Droit = +offset
    if (location.cote == 'G') {
      baseX -= gondoleOffset * 2;
    } else {
      baseX += gondoleOffset * 2;
    }

    print('📍 Coordonnées calculées pour $locationCode: x=$baseX, y=$y');
    return {'x': baseX, 'y': y};
  }

  // Vérifier si l'emplacement est valide pour un produit selon son type
  Map<String, dynamic> isValidPlacementForProduct(
    String locationCode,
    Product product,
  ) {
    final location = parseLocationCode(locationCode);
    int gondoleNum = int.tryParse(location.gondole) ?? 0;

    // Vérifications basées sur le type de produit
    if (product.type == ProductType.fragile) {
      if (gondoleNum > 2 || location.zone == 'E' || location.zone == 'D') {
        print(
          '❌ Placement invalide pour produit fragile: Gondole $gondoleNum, Zone ${location.zone}',
        );
        return {
          'isValid': false,
          'message':
              'Les produits fragiles doivent être placés sur les gondoles 1-2 uniquement et éviter les zones E et D.',
        };
      }
    }

    if (product.type == ProductType.liquid) {
      if (gondoleNum > 3 || (location.zone != 'B' && location.zone != 'F')) {
        print(
          '❌ Placement invalide pour produit liquide: Gondole $gondoleNum, Zone ${location.zone}',
        );
        return {
          'isValid': false,
          'message':
              'Les produits liquides doivent être placés sur les gondoles 1-3 et de préférence dans les zones B et F.',
        };
      }
    }

    print('✅ Placement valide pour produit: $locationCode');
    return {
      'isValid': true,
      'message': 'Emplacement approprié pour ce produit.',
    };
  }

  // Convertir un ancien format d'emplacement (F1-R02-E3) vers le nouveau format (F-02-G3)
  String convertLegacyLocationCode(String legacyCode) {
    // Format ancien: F1-R02-E3 où F1=Famille, R02=Rayon, E3=Étagère
    // Format nouveau: Z-NN-CN où Z=Zone, NN=Rayon, C=Côté, N=Gondole
    try {
      List<String> parts = legacyCode.split('-');
      if (parts.length != 3) {
        print('❌ Format legacy invalide: $legacyCode');
        return legacyCode; // Retourner tel quel si format incorrect
      }

      // Extraire la zone de la famille
      String famille = parts[0];
      String zone = famille.substring(0, 1).toUpperCase();

      // Extraire le numéro de rayon
      String rayonPart = parts[1];
      String rayon = rayonPart.substring(1); // Enlever le "R" initial

      // Extraire le côté et la gondole
      String etagere = parts[2];
      String cote = etagere.substring(0, 1).toUpperCase() == 'G' ? 'G' : 'D';
      String gondole = etagere.substring(1);

      String convertedCode = formatLocationCode(zone, rayon, cote, gondole);
      print('✅ Conversion legacy: $legacyCode -> $convertedCode');
      return convertedCode;
    } catch (e) {
      print('❌ Erreur conversion code legacy: $e');
      return legacyCode; // En cas d'erreur, retourner le code inchangé
    }
  }
}
