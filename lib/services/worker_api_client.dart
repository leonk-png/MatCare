import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'neon_auth_service.dart';

const _apiBaseUrl = String.fromEnvironment('MATCARE_API_BASE_URL');
typedef AccessTokenProvider = Future<String?> Function();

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
    required String baseUrl,
    required this._accessToken,
    http.Client? httpClient,
  }) : _baseUri = Uri.parse(baseUrl),
       _httpClient = httpClient ?? http.Client();

  final Uri _baseUri;
  final AccessTokenProvider _accessToken;
  final http.Client _httpClient;

  static bool get isConfigured => _apiBaseUrl.isNotEmpty;

  static bool get canUseRemoteApi => isConfigured && NeonAuthService.isAvailable;

  Future<T> get<T>(String path, T Function(Object?) decode) =>
      _send('GET', path, decode: decode);

  Future<T> post<T>(
    String path,
    Map<String, Object?> body,
    T Function(Object?) decode,
  ) => _send('POST', path, body: body, decode: decode);

  Future<T> put<T>(
    String path,
    Map<String, Object?> body,
    T Function(Object?) decode,
  ) => _send('PUT', path, body: body, decode: decode);

  Future<void> delete(String path) async {
    await _send<Object?>('DELETE', path, decode: (data) => data);
  }

  Future<Map<String, dynamic>> uploadFile({
    required String path,
    required String filePath,
    required String fileName,
    required String title,
    required String category,
    String? pregnancyProfileId,
  }) async {
    final token = await _requireToken();
    final uri = _resolveUri(path);
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['title'] = title
      ..fields['recordType'] = category
      ..files.add(await http.MultipartFile.fromPath('file', filePath, filename: fileName));
    if (pregnancyProfileId != null) request.fields['pregnancyProfileId'] = pregnancyProfileId;
    try {
      final streamed = await _httpClient.send(request).timeout(const Duration(minutes: 2));
      final response = await http.Response.fromStream(streamed);
      final data = _decodeEnvelope(response);
      if (data is! Map<String, dynamic>) {
        throw WorkerApiException(response.statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
      }
      return data;
    } on http.ClientException {
      throw const WorkerApiException(0, 'NETWORK_ERROR', 'Could not reach the MatCare API. Check your connection and try again.');
    } on TimeoutException {
      throw const WorkerApiException(0, 'NETWORK_TIMEOUT', 'The upload took too long. Please try again.');
    }
  }

  Future<Uint8List> downloadFile(String path) async {
    final token = await _requireToken();
    try {
      final response = await _httpClient.get(
        _resolveUri(path),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/octet-stream'},
      ).timeout(const Duration(minutes: 2));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _decodeEnvelope(response);
      }
      return response.bodyBytes;
    } on http.ClientException {
      throw const WorkerApiException(0, 'NETWORK_ERROR', 'Could not reach the MatCare API. Check your connection and try again.');
    } on TimeoutException {
      throw const WorkerApiException(0, 'NETWORK_TIMEOUT', 'The download took too long. Please try again.');
    }
  }

  Future<String> _requireToken() async {
    if (_baseUri.host.isEmpty) throw const WorkerApiException(0, 'API_URL_NOT_CONFIGURED', 'Set MATCARE_API_BASE_URL to use the MatCare API.');
    final token = await _accessToken();
    if (token == null || token.isEmpty) throw const WorkerApiException(401, 'AUTHENTICATION_PENDING', 'A signed-in session is required to use the protected API.');
    return token;
  }

  Uri _resolveUri(String path) => _baseUri.resolve(path.startsWith('/') ? path.substring(1) : path);

  Object? _decodeEnvelope(http.Response response) {
    Object? decoded;
    try { decoded = jsonDecode(response.body); }
    catch (_) { throw WorkerApiException(response.statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.'); }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final envelope = decoded is Map<String, dynamic> ? decoded['error'] : null;
      throw WorkerApiException(response.statusCode,
        envelope is Map<String, dynamic> ? envelope['code']?.toString() ?? 'REQUEST_FAILED' : 'REQUEST_FAILED',
        envelope is Map<String, dynamic> ? envelope['message']?.toString() ?? 'The request failed.' : 'The request failed.');
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) throw WorkerApiException(response.statusCode, 'INVALID_API_RESPONSE', 'The API returned an invalid response.');
    return decoded['data'];
  }

  Future<T> _send<T>(
    String method,
    String path, {
    Map<String, Object?>? body,
    required T Function(Object?) decode,
  }) async {
    if (_baseUri.host.isEmpty) {
      throw const WorkerApiException(
        0,
        'API_URL_NOT_CONFIGURED',
        'Set MATCARE_API_BASE_URL to use the MatCare API.',
      );
    }
    final token = await _accessToken();
    if (token == null || token.isEmpty) {
      throw const WorkerApiException(
        401,
        'AUTHENTICATION_PENDING',
        'A signed-in session is required to use the protected API.',
      );
    }
    final uri = _baseUri.resolve(
      path.startsWith('/') ? path.substring(1) : path,
    );
    late final http.StreamedResponse response;
    try {
      response = await _httpClient
          .send(
            http.Request(method, uri)
              ..headers.addAll({
                'Authorization': 'Bearer $token',
                'Accept': 'application/json',
                if (body != null) 'Content-Type': 'application/json',
              })
              ..body = body == null ? '' : jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
    } on http.ClientException {
      throw const WorkerApiException(
        0,
        'NETWORK_ERROR',
        'Could not reach the MatCare API. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const WorkerApiException(
        0,
        'NETWORK_TIMEOUT',
        'The MatCare API did not respond in time. Please try again.',
      );
    }
    final text = await response.stream.bytesToString();
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      throw WorkerApiException(
        response.statusCode,
        'INVALID_API_RESPONSE',
        'The API returned an invalid response.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final envelope = decoded is Map<String, dynamic>
          ? decoded['error']
          : null;
      throw WorkerApiException(
        response.statusCode,
        envelope is Map<String, dynamic>
            ? envelope['code']?.toString() ?? 'REQUEST_FAILED'
            : 'REQUEST_FAILED',
        envelope is Map<String, dynamic>
            ? envelope['message']?.toString() ?? 'The request failed.'
            : 'The request failed.',
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw WorkerApiException(
        response.statusCode,
        'INVALID_API_RESPONSE',
        'The API returned an invalid response.',
      );
    }
    return decode(decoded['data']);
  }
}
