import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef JsonMap = Map<String, dynamic>;
typedef HeaderMap = Map<String, String>;

class ErpApiClient {
  ErpApiClient._();

  static final ErpApiClient instance = ErpApiClient._();

  static const String _defaultBaseUrl = 'https://steel-suvidha-erp.onrender.com';
  static const String _primaryTokenKey = 'auth_token';
  static const List<String> _tokenKeys = [
    'auth_token',
    'token',
    'access_token',
    'jwt',
  ];

  String get baseUrl {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.trim().isNotEmpty) {
      return envUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    return _defaultBaseUrl;
  }

  Uri _buildUri(String path, [JsonMap? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    if (query == null || query.isEmpty) {
      return uri;
    }
    final qp = <String, String>{};
    query.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        qp[key] = value.toString().trim();
      }
    });
    return uri.replace(
      queryParameters: {...uri.queryParameters, ...qp},
    );
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      await clearToken();
      return;
    }
    await prefs.setString(_primaryTokenKey, trimmed);
    await prefs.setString('token', trimmed);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _tokenKeys) {
      final val = prefs.getString(key);
      if (val != null && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return null;
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _tokenKeys) {
      await prefs.remove(key);
    }
  }

  Future<HeaderMap> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<JsonMap> get(String path, [JsonMap? query]) async {
    final uri = _buildUri(path, query);
    final response = await http.get(uri, headers: await _headers());
    return _decodeResponse(response);
  }

  Future<JsonMap> post(String path, [JsonMap? body]) async {
    final uri = _buildUri(path);
    final response = await http.post(
      uri,
      headers: await _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _decodeResponse(response);
  }

  Future<JsonMap> patch(String path, [JsonMap? body]) async {
    final uri = _buildUri(path);
    final response = await http.patch(
      uri,
      headers: await _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _decodeResponse(response);
  }

  Future<JsonMap> delete(String path, [JsonMap? body]) async {
    final uri = _buildUri(path);
    final response = await http.delete(
      uri,
      headers: await _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _decodeResponse(response);
  }

  JsonMap _decodeResponse(http.Response response) {
    final raw = response.body.trim();
    dynamic decoded;
    if (raw.isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        decoded = raw;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (decoded is Map && decoded['error'] != null) {
        throw Exception(decoded['error'].toString());
      }
      if (decoded is Map && decoded['message'] != null) {
        throw Exception(decoded['message'].toString());
      }
      throw Exception(
        'Request failed (${response.statusCode}): ${raw.isNotEmpty ? raw : response.reasonPhrase}',
      );
    }

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{'data': decoded};
  }
}