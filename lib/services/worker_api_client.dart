import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'clerk_auth_service.dart';

typedef AccessTokenProvider = Future<String?> Function();
const _configuredApiBaseUrl = String.fromEnvironment(
  'MATCARE_API_BASE_URL',
  defaultValue: '',
);
// Android emulators reach the host machine through 10.0.2.2. Loopback works
// for desktop, web, and iOS simulator debug builds.
final _apiBaseUrl = _configuredApiBaseUrl.isNotEmpty
    ? _configuredApiBaseUrl
    : kReleaseMode
    ? 'https://matcare.dpdns.org/'
    : defaultTargetPlatform == TargetPlatform.android && !kIsWeb
    ? 'http://10.0.2.2:8787'
    : 'http://127.0.0.1:8787';
final http.Client _sharedHttpClient = http.Client();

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
    String? baseUrl,
    required this.accessToken,
    http.Client? httpClient,
    this.requestTimeout = const Duration(seconds: 30),
  }) : _baseUri = Uri.parse(baseUrl ?? _apiBaseUrl),
       _httpClient = httpClient ?? _sharedHttpClient;

  final Uri _baseUri;
  final AccessTokenProvider accessToken;
  final http.Client _httpClient;
  final Duration requestTimeout;
  Uri get baseUri => _baseUri;

  static bool get isConfigured => _apiBaseUrl.isNotEmpty;

  static bool get canUseRemoteApi =>
      isConfigured && ClerkAuthService.isAvailable;

  Future<T> _withRequestTimeout<T>(
    Future<T> Function(Future<void> abortTrigger) request,
  ) async {
    final abort = Completer<void>();
    try {
      return await request(abort.future).timeout(
        requestTimeout,
        onTimeout: () {
          if (!abort.isCompleted) abort.complete();
          throw const WorkerApiException(
            0,
            'REQUEST_TIMEOUT',
            'The request took too long. Check your connection and try again.',
          );
        },
      );
    } on TimeoutException {
      if (!abort.isCompleted) abort.complete();
      throw const WorkerApiException(
        0,
        'REQUEST_TIMEOUT',
        'The request took too long. Check your connection and try again.',
      );
    }
  }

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

  /// Public, bearer-link endpoint. The link token travels in the POST body,
  /// not in the request URL or server access logs.
  Future<T> postPublic<T>(
    String path,
    Map<String, Object?> body,
    T Function(Object?) decode,
  ) => _send('POST', path, body: body, decode: decode, authenticated: false);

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
    return _withRequestTimeout((abortTrigger) async {
      final uri = _resolve(path);
      final token = await _requireToken();
      final request =
          http.AbortableMultipartRequest(
              'POST',
              uri,
              abortTrigger: abortTrigger,
            )
            ..headers.addAll({
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            })
            ..fields['title'] = title
            ..fields['recordType'] = category
            ..files.add(
              http.MultipartFile.fromBytes('file', bytes, filename: fileName),
            );
      final response = await _httpClient.send(request);
      final text = await response.stream.bytesToString();
      final data = _decodeResponse(response.statusCode, text);
      if (data is! Map<String, dynamic>) {
        throw WorkerApiException(
          response.statusCode,
          'INVALID_API_RESPONSE',
          'The API returned an invalid response.',
        );
      }
      return data;
    });
  }

  Future<Map<String, dynamic>> uploadFile({
    required String path,
    required String filePath,
    required String fileName,
    required String title,
    required String category,
  }) async {
    return _withRequestTimeout((abortTrigger) async {
      final uri = _resolve(path);
      final token = await _requireToken();
      final request =
          http.AbortableMultipartRequest(
              'POST',
              uri,
              abortTrigger: abortTrigger,
            )
            ..headers.addAll({
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            })
            ..fields['title'] = title
            ..fields['recordType'] = category
            ..files.add(
              await http.MultipartFile.fromPath(
                'file',
                filePath,
                filename: fileName,
              ),
            );
      final response = await _httpClient.send(request);
      final text = await response.stream.bytesToString();
      final data = _decodeResponse(response.statusCode, text);
      if (data is! Map<String, dynamic>) {
        throw WorkerApiException(
          response.statusCode,
          'INVALID_API_RESPONSE',
          'The API returned an invalid response.',
        );
      }
      return data;
    });
  }

  Future<Uint8List> downloadFile(String path) async {
    return _withRequestTimeout((abortTrigger) async {
      final uri = _resolve(path);
      final token = await _requireToken();
      final response = await _httpClient.send(
        http.AbortableRequest('GET', uri, abortTrigger: abortTrigger)
          ..headers.addAll({
            'Authorization': 'Bearer $token',
            'Accept': 'application/octet-stream',
          }),
      );
      final bytes = await response.stream.toBytes();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _throwApiError(
          response.statusCode,
          utf8.decode(bytes, allowMalformed: true),
        );
      }
      return Uint8List.fromList(bytes);
    });
  }

  Future<String> _requireToken() async {
    if (_baseUri.host.isEmpty) {
      throw const WorkerApiException(
        0,
        'API_URL_NOT_CONFIGURED',
        'Set MATCARE_API_BASE_URL to use the MatCare API.',
      );
    }
    final token = await accessToken();
    if (token == null || token.isEmpty) {
      throw const WorkerApiException(
        401,
        'AUTHENTICATION_PENDING',
        'Sign in before using the protected API.',
      );
    }
    return token;
  }

  Uri _resolve(String path) {
    if (!kReleaseMode) {
      return _baseUri.resolve(path.startsWith('/') ? path.substring(1) : path);
    }
    if (_baseUri.scheme != 'https' ||
        _baseUri.host == 'localhost' ||
        _baseUri.host == '127.0.0.1' ||
        _baseUri.host == '::1') {
      throw const WorkerApiException(
        0,
        'INSECURE_API_URL',
        'A production HTTPS API URL is required for this feature.',
      );
    }
    return _baseUri.resolve(path.startsWith('/') ? path.substring(1) : path);
  }

  Object? _decodeResponse(int statusCode, String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      throw WorkerApiException(
        statusCode,
        'INVALID_API_RESPONSE',
        'The API returned an invalid response.',
      );
    }
    if (statusCode < 200 || statusCode >= 300) _throwApiError(statusCode, text);
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw WorkerApiException(
        statusCode,
        'INVALID_API_RESPONSE',
        'The API returned an invalid response.',
      );
    }
    return decoded['data'];
  }

  Never _throwApiError(int statusCode, String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {}
    final envelope = decoded is Map<String, dynamic> ? decoded['error'] : null;
    throw WorkerApiException(
      statusCode,
      envelope is Map<String, dynamic>
          ? envelope['code']?.toString() ?? 'REQUEST_FAILED'
          : 'REQUEST_FAILED',
      envelope is Map<String, dynamic>
          ? envelope['message']?.toString() ?? 'The request failed.'
          : 'The request failed.',
    );
  }

  Future<T> _send<T>(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool authenticated = true,
    required T Function(Object?) decode,
  }) async {
    return _withRequestTimeout((abortTrigger) async {
      if (_baseUri.host.isEmpty) {
        throw const WorkerApiException(
          0,
          'API_URL_NOT_CONFIGURED',
          'Set MATCARE_API_BASE_URL to use the MatCare API.',
        );
      }
      final token = authenticated ? await _requireToken() : null;
      final uri = _resolve(path);
      final http.StreamedResponse response;
      try {
        response = await _httpClient.send(
          http.AbortableRequest(method, uri, abortTrigger: abortTrigger)
            ..headers.addAll({
              if (token != null) 'Authorization': 'Bearer $token',
              'Accept': 'application/json',
              if (body != null) 'Content-Type': 'application/json',
            })
            ..body = body == null ? '' : jsonEncode(body),
        );
      } on http.ClientException catch (error) {
        throw WorkerApiException(
          0,
          'NETWORK_UNREACHABLE',
          'Unable to reach the MatCare server (${_baseUri.origin}). '
              'Check your connection or ensure the backend server is running. (${error.message})',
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
    });
  }
}
