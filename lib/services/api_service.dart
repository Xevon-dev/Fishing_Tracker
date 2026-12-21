import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiService {
  static const String _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  static const String baseUrl = '$_apiBaseUrl/api/auth';
  static const String fishingBaseUrl = '$_apiBaseUrl/api/fishing';

  static const FlutterSecureStorage storage = FlutterSecureStorage();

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
    await storage.delete(key: 'username');
  }

  Future<String?> getAccessToken() {
    return storage.read(key: 'access_token');
  }

  Future<String?> getUsername() {
    return storage.read(key: 'username');
  }

  Future<bool> _refreshAccessToken() async {
    final refreshToken = await storage.read(key: 'refresh_token');
    if (refreshToken == null) return false;

    final response = await http.post(
      Uri.parse('$baseUrl/token/refresh/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'refresh': refreshToken}),
    );

    if (response.statusCode != 200) return false;

    final data = jsonDecode(response.body);
    await storage.write(key: 'access_token', value: data['access']);
    return true;
  }

  Future<http.Response> _sendFishingRequest(
    String method,
    String path,
    Map<String, dynamic>? body,
  ) async {
    final token = await getAccessToken();
    final client = http.Client();
    try {
      final request = http.Request(method, Uri.parse('$fishingBaseUrl/$path'));
      request.headers['Content-Type'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (body != null) request.body = jsonEncode(body);
      final streamed = await client.send(request);
      return await http.Response.fromStream(streamed);
    } finally {
      client.close();
    }
  }

  Future<dynamic> _fishingRequest(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    var response = await _sendFishingRequest(method, path, body);

    if (response.statusCode == 401 && await _refreshAccessToken()) {
      response = await _sendFishingRequest(method, path, body);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response));
    }
    if (response.body.isEmpty) return null;
    return jsonDecode(response.body);
  }

  Future<List<dynamic>> getTackleSets() async {
    final data = await _fishingRequest('GET', 'tackle-sets/');
    return (data as List<dynamic>?) ?? [];
  }

  Future<dynamic> saveTackleSet({
    required String name,
    required List<Map<String, dynamic>> parameters,
    String? id,
  }) {
    return _fishingRequest(
      id == null ? 'POST' : 'PATCH',
      id == null ? 'tackle-sets/' : 'tackle-sets/$id/',
      body: {'name': name, 'parameters': parameters},
    );
  }

  Future<dynamic> deleteTackleSet(String id) {
    return _fishingRequest('DELETE', 'tackle-sets/$id/');
  }

  Future<List<dynamic>> getFishingSessions() async {
    final data = await _fishingRequest('GET', 'sessions/');
    return (data as List<dynamic>?) ?? [];
  }

  Future<dynamic> createFishingSession(Map<String, dynamic> data) {
    return _fishingRequest('POST', 'sessions/', body: data);
  }

  Future<dynamic> updateFishingSession(
    String id,
    Map<String, dynamic> data,
  ) {
    return _fishingRequest('PATCH', 'sessions/$id/', body: data);
  }

  Future<dynamic> deleteFishingSession(String id) {
    return _fishingRequest('DELETE', 'sessions/$id/');
  }

  Future<dynamic> createSessionTackle(Map<String, dynamic> data) {
    return _fishingRequest('POST', 'session-tackles/', body: data);
  }

  Future<dynamic> deleteSessionTackle(String id) {
    return _fishingRequest('DELETE', 'session-tackles/$id/');
  }

  Future<dynamic> createCast(Map<String, dynamic> data) {
    return _fishingRequest('POST', 'casts/', body: data);
  }

  Future<dynamic> createCatch(Map<String, dynamic> data) {
    return _fishingRequest('POST', 'catches/', body: data);
  }

  Future<dynamic> createNeighborNote(Map<String, dynamic> data) {
    return _fishingRequest('POST', 'neighbor-notes/', body: data);
  }

  Future<dynamic> updateNeighborNote(
    String id,
    Map<String, dynamic> data,
  ) {
    return _fishingRequest('PATCH', 'neighbor-notes/$id/', body: data);
  }

  Future<dynamic> deleteNeighborNote(String id) {
    return _fishingRequest('DELETE', 'neighbor-notes/$id/');
  }
}
