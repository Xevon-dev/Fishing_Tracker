import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:8000/api/auth';

  static const FlutterSecureStorage storage =
      FlutterSecureStorage();

  String _errorMessage(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return data.values.expand((value) {
          if (value is List) return value.map((item) => item.toString());
          return [value.toString()];
        }).join('\n');
      }
    } catch (_) {
      // Use the raw response when it is not JSON.
    }
    return 'Помилка сервера (${response.statusCode})';
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode != 201) {
      throw Exception(_errorMessage(response));
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }

    final data = jsonDecode(response.body);

    await storage.write(
      key: 'access_token',
      value: data['access'],
    );

    await storage.write(
      key: 'refresh_token',
      value: data['refresh'],
    );

    await storage.write(
      key: 'username',
      value: username,
    );
  }

  Future<void> logout() async {
    await storage.delete(key: 'access_token');
    await storage.delete(key: 'refresh_token');
  }

  Future<String?> getAccessToken() {
    return storage.read(key: 'access_token');
  }

  Future<String?> getUsername() {
    return storage.read(key: 'username');
  }
}
