// lib/core/network/api_client.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../storage/secure_storage.dart';

class ApiClient {
  final SecureStorageService _storage;
  final http.Client _client;

  ApiClient(this._storage) : _client = http.Client();

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);
  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) => _request('POST', path, body: body);
  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? body}) => _request('PATCH', path, body: body);
  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>> _request(String method, String path, {Map<String, dynamic>? body}) async {
    final token = await _storage.getToken();
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');

    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    http.Response response;
    switch (method) {
      case 'GET':    response = await _client.get(uri, headers: headers); break;
      case 'POST':   response = await _client.post(uri, headers: headers, body: body != null ? jsonEncode(body) : null); break;
      case 'PATCH':  response = await _client.patch(uri, headers: headers, body: body != null ? jsonEncode(body) : null); break;
      case 'DELETE': response = await _client.delete(uri, headers: headers); break;
      default: throw Exception('Unknown method: $method');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 400) {
      throw ApiException(
        statusCode: response.statusCode,
        message: decoded['error']?['message'] as String? ?? 'Request failed',
        code: decoded['error']?['code'] as String?,
      );
    }

    return decoded;
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;
  const ApiException({required this.statusCode, required this.message, this.code});
  @override String toString() => 'ApiException($statusCode): $message';
}