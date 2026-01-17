// import 'dart:convert';
// import 'package:http/http.dart' as http;

// class ApiService {
//   final String baseUrl = 'http://localhost:8000'; // FastAPI server port

//   Future<Map<String, dynamic>> sendMessage(String message, {String? domainFilter}) async {
//     try {
//       final response = await http.post(
//         Uri.parse('$baseUrl/chat'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'message': message,
//           'domain_filter': domainFilter,
//         }),
//       );

//       if (response.statusCode == 200) {
//         return jsonDecode(response.body);
//       } else {
//         final errorBody = jsonDecode(response.body);
//         throw Exception(errorBody['detail'] ?? 'Failed to send message: ${response.statusCode}');
//       }
//     } catch (e) {
//       if (e.toString().contains('Connection refused')) {
//         throw Exception('Could not connect to the server. Please make sure the server is running.');
//       }
//       throw Exception('Error communicating with server: $e');
//     }
//   }
// }

import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  final String baseUrl = 'http://192.168.88.199:8000'; // FastAPI server on local network

  Future<Map<String, dynamic>> sendMessage(String message, {String? domainFilter}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': message,
          'domain_filter': domainFilter, // Correction : tiret bas au lieu de tiret
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['detail'] ?? 'Failed to send message: ${response.statusCode}');
      }
    } catch (e) {
      if (e.toString().contains('Connection refused')) {
        throw Exception('Could not connect to the server. Please make sure the server is running.');
      }
      throw Exception('Error communicating with server: $e');
    }
  }
}