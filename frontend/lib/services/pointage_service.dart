import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

class PointageService {
  static const String baseUrl = "http://192.168.43.67:3000";

  Future<String?> _getEmployeeId() async {
    final prefs = await SharedPreferences.getInstance();
    final employeeId = prefs.getString('userId');
    if (employeeId == null) {
      developer.log('❌ Employee ID not found in SharedPreferences');
    } else {
      developer.log('✅ Retrieved Employee ID: $employeeId');
    }
    return employeeId;
  }

  Future<Map<String, dynamic>> createPointage(String taskType) async {
    final employeeId = await _getEmployeeId();
    if (employeeId == null) {
      throw Exception('Employee ID not found. Please log in again.');
    }

    final url = Uri.parse('$baseUrl/pointages');
    developer.log('📤 Sending POST request to $url');
    try {
      final startTime = DateTime.now().toIso8601String().split('.')[0] + 'Z';
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'employeeId': employeeId,
          'taskType': taskType,
          'startTime': startTime,
        }),
      );

      developer.log('📥 Response status: ${response.statusCode}');
      developer.log('📥 Response body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Failed to create pointage: Status ${response.statusCode}, ${response.body}',
        );
      }
    } catch (e) {
      developer.log('❌ Error in createPointage: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> endPointage(
    String pointageId,
    DateTime endTime,
  ) async {
    final url = Uri.parse('$baseUrl/pointages/$pointageId/end');
    developer.log('📤 Sending POST request to $url');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'endTime': endTime.toIso8601String().split('.')[0] + 'Z',
        }),
      );

      developer.log('📥 Response status: ${response.statusCode}');
      developer.log('📥 Response body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Failed to end pointage: Status ${response.statusCode}, ${response.body}',
        );
      }
    } catch (e) {
      developer.log('❌ Error in endPointage: $e');
      rethrow;
    }
  }
}
