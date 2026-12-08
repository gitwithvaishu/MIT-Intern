
import 'dart:convert';
import 'package:http/http.dart' as http;

class RobotApi {
  // Replace with your laptop's actual IPv4 address.
  static const String baseUrl = 'http://10.121.XXX.XX:5000';

  static Future<bool> sendMotorCommand({
    required String direction,
    required int speedA,
    required int speedB,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/motor'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'direction': direction,
              'speedA': speedA,
              'speedB': speedB,
            }),
          )
          .timeout(const Duration(seconds: 3));

      return response.statusCode == 200;
    } catch (e) {
      print('Motor API Error: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getStatus() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/status'))
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      return null;
    } catch (e) {
      print('Status API Error: $e');
      return null;
    }
  }

  static Future<bool> checkServer() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 3));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
