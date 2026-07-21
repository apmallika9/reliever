import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'error_response.dart';

class ApiClient {
  ApiClient({
    TokenStorage? tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
  })  : _tokenStorage = tokenStorage ?? TokenStorage(),
        _httpClient = httpClient ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.baseUrl;

  final TokenStorage _tokenStorage;
  final http.Client _httpClient;
  final String _baseUrl;

  TokenStorage get tokenStorage => _tokenStorage;

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) {
    return _send('POST', path, body: body, authenticated: authenticated);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) {
    return _send('PUT', path, body: body, authenticated: authenticated);
  }

  Future<void> delete(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async {
    final uri = Uri.parse('$_baseUrl${AppConfig.apiPrefix}$path');
    final headers = await _headers(authenticated: authenticated);
    final response = await _execute(
      () => _httpClient.delete(
        uri,
        headers: headers,
        body: body == null ? null : jsonEncode(body),
      ),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw _parseError(response);
  }

  Future<Map<String, dynamic>> get(String path, {bool authenticated = false}) {
    return _send('GET', path, authenticated: authenticated);
  }

  Future<List<dynamic>> getList(String path, {bool authenticated = false}) async {
    final uri = Uri.parse('$_baseUrl${AppConfig.apiPrefix}$path');
    final headers = await _headers(authenticated: authenticated);

    final response = await _execute(() => _httpClient.get(uri, headers: headers));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as List<dynamic>;
    }
    throw _parseError(response);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = false,
  }) async {
    final uri = Uri.parse('$_baseUrl${AppConfig.apiPrefix}$path');
    final headers = await _headers(authenticated: authenticated);

    final response = await _execute(() {
      switch (method) {
        case 'GET':
          return _httpClient.get(uri, headers: headers);
        case 'PUT':
          return _httpClient.put(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          );
        case 'POST':
        default:
          return _httpClient.post(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          );
      }
    });

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        return {};
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw _parseError(response);
  }

  Future<http.Response> _execute(Future<http.Response> Function() request) async {
    try {
      return await request();
    } catch (_) {
      throw ApiException.network(
        'Unable to reach the server. Is the backend running?',
      );
    }
  }

  Future<Map<String, String>> _headers({required bool authenticated}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      // Skip ngrok free-tier browser interstitial for API calls.
      'ngrok-skip-browser-warning': 'true',
    };
    if (authenticated) {
      final token = await _tokenStorage.getAccessToken();
      if (token == null || token.isEmpty) {
        throw ApiException(
          statusCode: 401,
          code: 'UNAUTHORIZED',
          message: 'Session expired. Please sign in again.',
        );
      }
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  ApiException _parseError(http.Response response) {
    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final error = ApiException.fromErrorResponse(ErrorResponse.fromJson(json));
      if (response.statusCode == 403 && error.code == 'FORBIDDEN') {
        return ApiException(
          statusCode: 403,
          code: error.code,
          message:
              'Access denied — your session may have expired. Sign in again as a worker.',
        );
      }
      if (response.statusCode == 401) {
        return ApiException(
          statusCode: 401,
          code: error.code,
          message: 'Session expired. Please sign in again.',
        );
      }
      return error;
    } catch (_) {
      return ApiException(
        statusCode: response.statusCode,
        code: 'HTTP_${response.statusCode}',
        message: 'Request failed with status ${response.statusCode}',
      );
    }
  }

  void dispose() => _httpClient.close();
}
