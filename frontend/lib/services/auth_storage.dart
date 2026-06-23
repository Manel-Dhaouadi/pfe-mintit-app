import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  static final AuthStorage _instance = AuthStorage._internal();
  factory AuthStorage() => _instance;
  AuthStorage._internal();

  Future<File> get _authFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/auth_data.json');
  }

  Future<void> saveAuthData(
    String token,
    String userId, {
    String? userName,
  }) async {
    try {
      final file = await _authFile;
      final data = {
        'token': token,
        'userId': userId,
        'userName': userName,
        'timestamp': DateTime.now().toIso8601String(),
      };
      await file.writeAsString(json.encode(data));
    } catch (e) {
      print('Erreur lors de la sauvegarde des données d\'authentification: $e');
    }
  }

  Future<Map<String, dynamic>?> readAuthData() async {
    try {
      final file = await _authFile;
      if (!file.existsSync()) {
        return null;
      }
      final contents = await file.readAsString();
      return json.decode(contents);
    } catch (e) {
      print('Erreur lors de la lecture des données d\'authentification: $e');
      return null;
    }
  }

  Future<void> clearAuthData() async {
    try {
      final file = await _authFile;
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (e) {
      print(
        'Erreur lors de la suppression des données d\'authentification: $e',
      );
    }
  }

  Future<bool> restoreAuthToPrefs() async {
    try {
      final authData = await readAuthData();
      if (authData == null) {
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', authData['token']);
      await prefs.setString('userId', authData['userId']);
      if (authData['userName'] != null) {
        await prefs.setString('userName', authData['userName']);
      }
      return true;
    } catch (e) {
      print(
        'Erreur lors de la restauration des données d\'authentification: $e',
      );
      return false;
    }
  }
}
