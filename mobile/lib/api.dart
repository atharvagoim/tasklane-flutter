import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Backend address. Set at build time: --dart-define=API_URL=https://your-server
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:5000');

class ApiException implements Exception {
  ApiException(this.message, [this.status = 0]);
  final String message;
  final int status;
  @override
  String toString() => message;
}

/// Where the session cookie is kept between app launches.
abstract class SessionStore {
  Future<String?> read();
  Future<void> write(String? value);
}

class SecureSessionStore implements SessionStore {
  static const _storage = FlutterSecureStorage();
  static const _key = 'session';

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? value) =>
      value == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: value);
}

class Api {
  Api(this.store, {this.baseUrl = apiUrl, http.Client? client}) : _client = client ?? http.Client();

  final SessionStore store;
  final String baseUrl;
  final http.Client _client;
  String? _cookie;

  /// Called when the server says the session is no longer valid.
  void Function()? onSignedOut;

  bool get hasSession => _cookie != null;

  Future<void> restore() async => _cookie = await store.read();

  Future<void> clearSession() async {
    _cookie = null;
    await store.write(null);
  }

  Future<Map<String, dynamic>> get(String path, [Map<String, String>? query]) => _send('GET', path, query: query);
  Future<Map<String, dynamic>> post(String path, [Object? body]) => _send('POST', path, body: body);
  Future<Map<String, dynamic>> patch(String path, Object body) => _send('PATCH', path, body: body);
  Future<Map<String, dynamic>> put(String path, Object body) => _send('PUT', path, body: body);
  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  /// The signed-in user's picture.
  Future<List<int>> avatar() async {
    final response = await _client.get(Uri.parse('$baseUrl/api/auth/me/avatar'), headers: {'Cookie': ?_cookie});
    if (response.statusCode != 200) throw ApiException('No picture', response.statusCode);
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> _send(String method, String path, {Object? body, Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl/api$path').replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers['X-Requested-With'] = 'tasklane'
      ..headers['Content-Type'] = 'application/json';
    if (_cookie != null) request.headers['Cookie'] = _cookie!;
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(Duration(seconds: path.startsWith('/ai/') ? 90 : 30)))
          .timeout(Duration(seconds: path.startsWith('/ai/') ? 90 : 30));
    } on TimeoutException {
      throw ApiException('The server took too long to answer');
    } on Exception {
      throw ApiException('Cannot reach the server. Check your internet connection.');
    }

    final session = RegExp(r'(?:^|,\s*)session=([^;]*)').firstMatch(response.headers['set-cookie'] ?? '');
    if (session != null) {
      final value = session.group(1)!;
      _cookie = value.isEmpty ? null : 'session=$value';
      await store.write(_cookie);
    }

    Map<String, dynamic> data = {};
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {
        if (response.statusCode < 300) throw ApiException('Unexpected reply from the server');
      }
    }
    if (response.statusCode >= 300) {
      if (response.statusCode == 401 && path != '/auth/login') {
        await clearSession();
        onSignedOut?.call();
      }
      throw ApiException(data['error'] as String? ?? 'Request failed', response.statusCode);
    }
    return data;
  }
}
