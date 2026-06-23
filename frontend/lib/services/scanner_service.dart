import 'dart:developer' as developer;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:barcode_scan2/barcode_scan2.dart';

class ScannerService {
  // Scanner un code-barres de produit
  Future<String?> scanBarcodeWithContext(BuildContext context) async {
    return _performScan(context, 'Scanner code-barres produit');
  }

  // Scanner spécifiquement un code d'emplacement
  Future<String?> scanLocationWithContext(BuildContext context) async {
    return _performScan(context, 'Scanner code emplacement');
  }

  // Méthode commune pour effectuer le scan
  Future<String?> _performScan(BuildContext context, String title) async {
    try {
      var scanOptions = ScanOptions(
        restrictFormat: [
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.upce,
          BarcodeFormat.code39,
          BarcodeFormat.code93,
          BarcodeFormat.code128,
          BarcodeFormat.qr,
          BarcodeFormat.dataMatrix,
        ],
        useCamera: -1,
        android: AndroidOptions(useAutoFocus: true, aspectTolerance: 0.5),
        strings: {
          'cancel': 'Annuler',
          'flash_on': 'Activer flash',
          'flash_off': 'Désactiver flash',
          'title': title,
        },
      );

      var scanResult = await BarcodeScanner.scan(options: scanOptions);

      if (scanResult.type == ResultType.Barcode) {
        developer.log('✅ Code scanné avec succès: ${scanResult.rawContent}');
        return scanResult.rawContent;
      }
    } on PlatformException catch (e) {
      if (e.code == BarcodeScanner.cameraAccessDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Accès à la caméra refusé. Veuillez autoriser l\'accès dans les paramètres.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du scan: ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      developer.log('❌ Erreur PlatformException lors du scan: $e');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Une erreur inattendue s\'est produite lors du scan'),
          backgroundColor: Colors.red,
        ),
      );
      developer.log('❌ Erreur inattendue lors du scan: $e');
    }

    return null;
  }

  // Version alternative du scanner
  Future<String?> scanBarcodeDialog(BuildContext context) async {
    return scanBarcodeWithContext(context);
  }

  // Scan spécifique pour l'emplacement
  Future<String?> scanLocationDialog(BuildContext context) async {
    return scanLocationWithContext(context);
  }

  // Pour compatibilité avec l'ancien code
  Future<String?> scanBarcode() async {
    developer.log('⚠️ Méthode scanBarcode obsolète appelée');
    return null;
  }

  // Valider un code-barres saisi manuellement
  bool isValidBarcode(String barcode) {
    final RegExp regex = RegExp(r'^\d{8,14}$');
    bool isValid = regex.hasMatch(barcode);
    developer.log(
      '🔍 Validation code-barres: $barcode -> ${isValid ? "Valide" : "Invalide"}',
    );
    return isValid;
  }

  // Valider un code d'emplacement
  bool isValidLocation(String locationCode) {
    final RegExp regex = RegExp(r'^[A-Z]-\d{2}-[GD][1-5]$');
    bool isValid = regex.hasMatch(locationCode);
    developer.log(
      '🔍 Validation code emplacement: $locationCode -> ${isValid ? "Valide" : "Invalide"}',
    );
    return isValid;
  }

  // Décoder le code EAN-13 pour extraire les données de localisation
  Future<Map<String, String>?> decodeLocationCode(String ean13Code) async {
    try {
      developer.log('🔍 Début du décodage EAN-13: $ean13Code');
      if (ean13Code.length != 13 || !RegExp(r'^\d+$').hasMatch(ean13Code)) {
        developer.log(
          '❌ Code EAN-13 invalide: $ean13Code (doit être 13 chiffres)',
        );
        return null;
      }

      // Valider le checksum
      int sum = 0;
      for (int i = 0; i < 12; i++) {
        int digit = int.parse(ean13Code[i]);
        sum += (i % 2 == 0) ? digit : digit * 3;
      }
      int checksum = (10 - (sum % 10)) % 10;
      if (checksum != int.parse(ean13Code[12])) {
        developer.log(
          '❌ Checksum invalide: $ean13Code (attendu: $checksum, trouvé: ${ean13Code[12]})',
        );
        return null;
      }

      // Extraire les composants
      String prefix = ean13Code.substring(0, 3);
      String zoneDigits = ean13Code.substring(3, 5);
      String rayon = ean13Code.substring(5, 7);
      String coteDigit = ean13Code.substring(7, 8);
      String gondole = ean13Code.substring(8, 9);
      String filler = ean13Code.substring(9, 12);

      developer.log(
        '🔍 Composants extraits: Préfixe=$prefix, Zone=$zoneDigits, Rayon=$rayon, Côté=$coteDigit, Gondole=$gondole, Filler=$filler',
      );

      // Valider le préfixe
      if (prefix != '123' && prefix != '000') {
        developer.log('❌ Préfixe invalide: $prefix (attendu: 123 ou 000)');
        return null;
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

      developer.log(
        '✅ Code EAN-13 décodé: $ean13Code -> Zone: $zone, Rayon: $rayon, Côté: $cote, Gondole: $gondoleNum',
      );
      return {
        'zone': zone,
        'rayon': rayon,
        'cote': cote,
        'gondole': gondoleNum.toString(),
      };
    } catch (e) {
      developer.log('❌ Erreur lors du décodage EAN-13: $e');
      return null;
    }
  }
}
