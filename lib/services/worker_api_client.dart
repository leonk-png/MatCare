import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'neon_auth_service.dart';

typedef AccessTokenProvider = Future<String?> Function();
const _apiBaseUrl = String.fromEnvironment(
  'MATCARE_API_BASE_URL',
  defaultValue: 'http://localhost:8787',
);

class WorkerApiException implements Exception {
  const WorkerApiException(this.statusCode, this.code, this.message);
  final int statusCode;
  final String code;
  final String message;
  @override
  String toString() => message;
}

/// Small HTTP boundary for the Cloudflare Worker API. It never connects to Neon.
class WorkerApiClient {
  WorkerApiClient({
    String baseUrl = _apiBaseUrl,
    required this._accessToken,
    http.Client? httpClient,
  }) : _baseUri = Uri.parse(baseUrl),
       _httpClient = httpClient ?? http.Client();

  final Uri _baseUri;
  final AccessTokenProvider _accessToken;
  final http.Client _httpClient;

  static bool get isConfigured => _apiBaseUrl.isNotEmpty;

  static bool get canUseRemoteApi =>
      isConfigured && NeonAuthService.isAvailable;

  Future<T> get<T>(String path, T Function(Object?) decode) =>
      _send('GET', path, decode: decode);

  Future<T> post<T>(String path, Map<String, Object?> body, T Function(Object?) decode) =>
      _send('POST', path, body: body, decode: decode);

  Future<T> put<T>(String path, Map<String, Object?> body, T Function(Object?) decode) =>
      _send('PUT', path, body: body, decode: decode);

  Future<void> delete(String path) async {
    await _send<Object?>('DELETE', path, decode: (data) => data);
  }

  Future<Map<String, dynamic>> uploadBytes({
    required String path,
    required List<int> bytes,
    required String fileName,
    required String title,
    required String category,
  }) async {
    final uri = _resolve(path);
    final token = await _requireToken();
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({'Authorization': 'Bearer $token', 'Accept': 'application/json'})
      ..fields['title'] = title
      ..fields['recordType'] = category
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final response = await _httpClient.send(request);
    final text = await response.stream.bytesToString();
    final data = _decodeResponse(response.statusCode, text);
    if (data is! Map<String, dynamic>) {
      throw WorkerApiException(response.statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> uploadFile({
    required String path,
    required String filePath,
    required String fileName,
    required String title,
    required String category,
  }) async {
    final uri = _resolve(path);
    final token = await _requireToken();
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({'Authorization': 'Bearer $token', 'Accept': 'application/json'})
      ..fields['title'] = title
      ..fields['recordType'] = category
      ..files.add(await http.MultipartFile.fromPath('file', filePath, filename: fileName));
    final response = await _httpClient.send(request);
    final text = await response.stream.bytesToString();
    final data = _decodeResponse(response.statusCode, text);
    if (data is! Map<String, dynamic>) {
      throw WorkerApiException(response.statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
    }
    return data;
  }

  Future<Uint8List> downloadFile(String path) async {
    final uri = _resolve(path);
    final token = await _requireToken();
    final response = await _httpClient.send(http.Request('GET', uri)
      ..headers.addAll({'Authorization': 'Bearer $token', 'Accept': 'application/octet-stream'}));
    final bytes = await response.stream.toBytes();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwApiError(response.statusCode, utf8.decode(bytes, allowMalformed: true));
    }
    return Uint8List.fromList(bytes);
  }

  Future<String> _requireToken() async {
    if (_baseUri.host.isEmpty) {
      throw const WorkerApiException(0, 'API_URL_NOT_CONFIGURED', 'Set MATCARE_API_BASE_URL to use the MatCare API.');
    }
    final token = await _accessToken();
    if (token == null || token.isEmpty) {
      throw const WorkerApiException(401, 'AUTHENTICATION_PENDING', 'Sign in before using the protected API.');
    }
    return token;
  }

  Uri _resolve(String path) => _baseUri.resolve(path.startsWith('/') ? path.substring(1) : path);

  Object? _decodeResponse(int statusCode, String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      throw WorkerApiException(statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
    }
    if (statusCode < 200 || statusCode >= 300) _throwApiError(statusCode, text);
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw WorkerApiException(statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
    }
    return decoded['data'];
  }

  Never _throwApiError(int statusCode, String text) {
    Object? decoded;
    try { decoded = jsonDecode(text); } catch (_) {}
    final envelope = decoded is Map<String, dynamic> ? decoded['error'] : null;
    throw WorkerApiException(
      statusCode,
      envelope is Map<String, dynamic> ? envelope['code']?.toString() ?? 'REQUEST_FAILED' : 'REQUEST_FAILED',
      envelope is Map<String, dynamic> ? envelope['message']?.toString() ?? 'The request failed.' : 'The request failed.',
    );
  }

  Future<T> _send<T>(String method, String path, {Map<String, Object?>? body, required T Function(Object?) decode}) async {
    if (_baseUri.host.isEmpty) {
      throw const WorkerApiException(0, 'API_URL_NOT_CONFIGURED', 'Set MATCARE_API_BASE_URL to use the MatCare API.');
    }
    final token = await _requireToken();
    final uri = _resolve(path);
    final response = await _httpClient.send(http.Request(method, uri)
      ..headers.addAll({'Authorization': 'Bearer $token', 'Accept': 'application/json', if (body != null) 'Content-Type': 'application/json'})
      ..body = body == null ? '' : jsonEncode(body));
    final text = await response.stream.bytesToString();
    Object? decoded;
    try { decoded = jsonDecode(text); } catch (_) {
      throw WorkerApiException(response.statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final envelope = decoded is Map<String, dynamic> ? decoded['error'] : null;
      throw WorkerApiException(
        response.statusCode,
        envelope is Map<String, dynamic> ? envelope['code']?.toString() ?? 'REQUEST_FAILED' : 'REQUEST_FAILED',
        envelope is Map<String, dynamic> ? envelope['message']?.toString() ?? 'The request failed.' : 'The request failed.',
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw WorkerApiException(response.statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
    }
    return decode(decoded['data']);
  }
}
