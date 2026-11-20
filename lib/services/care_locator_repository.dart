import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/care_facility.dart';

// Default direct debug builds to the local Worker and release builds to the
// MatCare API host. MATCARE_API_BASE_URL can override either value.
const _configuredApiBaseUrl = String.fromEnvironment(
  'MATCARE_API_BASE_URL',
  defaultValue: '',
);
// Android emulators reach services on the host through 10.0.2.2. On desktop,
// web and iOS simulator builds, loopback reaches the local Wrangler process.
final _apiBaseUrl = _configuredApiBaseUrl.isNotEmpty
    ? _configuredApiBaseUrl
    : kReleaseMode
    ? 'https://matcare.dpdns.org/'
    : defaultTargetPlatform == TargetPlatform.android && !kIsWeb
    ? 'http://10.0.2.2:8787'
    : 'http://127.0.0.1:8787';
final http.Client _sharedLocatorHttpClient = http.Client();

class CareRoute {
  const CareRoute({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });
  final List<({double latitude, double longitude})> points;
  final double distanceMeters;
  final double durationSeconds;
}

class CareLocatorRepository {
  CareLocatorRepository({
    http.Client? client,
    String? baseUrl,
    this.searchTimeout = const Duration(seconds: 25),
    this.routeTimeout = const Duration(seconds: 20),
  }) : baseUrl = baseUrl ?? _apiBaseUrl,
       _client = client ?? _sharedLocatorHttpClient;
  final http.Client _client;
  final String baseUrl;
  final Duration searchTimeout;
  final Duration routeTimeout;

  Future<http.Response> _get(
    Uri uri, {
    required Duration timeout,
    Map<String, String> headers = const {},
  }) async {
    final abort = Completer<void>();
    Future<http.Response> request() async {
      final outgoing = http.AbortableRequest(
        'GET',
        uri,
        abortTrigger: abort.future,
      )..headers.addAll(headers);
      final response = await _client.send(outgoing);
      return http.Response.fromStream(response);
    }

    try {
      return await request().timeout(
        timeout,
        onTimeout: () {
          if (!abort.isCompleted) abort.complete();
          throw TimeoutException('Care locator request timed out.');
        },
      );
    } on TimeoutException {
      if (!abort.isCompleted) abort.complete();
      rethrow;
    }
  }

  Future<List<CareFacility>> search({
    required double latitude,
    required double longitude,
    String query = '',
    String? category,
    int radiusMeters = 10000,
  }) async {
    _validateBaseUrl();
    _validateLocation(latitude, longitude);
    if (radiusMeters < 500 || radiusMeters > 25000) {
      throw const CareLocatorException(
        'Search radius must be between 500 metres and 25 kilometres.',
      );
    }
    final trimmedQuery = query.trim();
    final boundedQuery = trimmedQuery.length > 80
        ? trimmedQuery.substring(0, 80)
        : trimmedQuery;
    final path = boundedQuery.isEmpty ? 'nearby' : 'search';
    final uri = Uri.parse(baseUrl)
        .resolve('/api/healthcare/$path')
        .replace(
          queryParameters: {
            // The public directory needs only a neighbourhood-scale center.
            'lat': ((latitude * 1000).roundToDouble() / 1000).toStringAsFixed(
              3,
            ),
            'lon': ((longitude * 1000).roundToDouble() / 1000).toStringAsFixed(
              3,
            ),
            'radius': '$radiusMeters',
            if (boundedQuery.isNotEmpty) 'q': boundedQuery,
            'category': ?category,
          },
        );
    late final http.Response response;
    try {
      response = await _get(
        uri,
        timeout: searchTimeout,
        headers: const {'Accept': 'application/json'},
      );
    } on Exception {
      throw CareLocatorException(
        'The care directory could not be reached. Check your connection and '
        'try again. If you are running MatCare locally, start the API from '
        'the project root with `npm run dev`.',
      );
    }
    final body = _json(response);
    final data = body['data'];
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        body['success'] != true ||
        data is! Map<String, dynamic>) {
      throw CareLocatorException(_errorMessage(body));
    }
    final rows = data['facilities'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map<String, dynamic>>()
        .map(CareFacilityJson.tryFromJson)
        .whereType<CareFacility>()
        .toList();
  }

  Future<CareRoute> route({
    required double fromLat,
    required double fromLon,
    required double toLat,
    required double toLon,
  }) async {
    _validateLocation(fromLat, fromLon);
    _validateLocation(toLat, toLon);
    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/$fromLon,$fromLat;$toLon,$toLat',
      {'overview': 'full', 'geometries': 'geojson', 'alternatives': 'false'},
    );
    late final http.Response response;
    try {
      response = await _get(uri, timeout: routeTimeout);
    } on Exception {
      throw const CareLocatorException(
        'A route is not available right now. Check your connection or try '
        'external navigation.',
      );
    }
    final body = _json(response);
    if (response.statusCode != 200 ||
        body['code'] != 'Ok' ||
        body['routes'] is! List ||
        (body['routes'] as List).isEmpty) {
      throw const CareLocatorException(
        'A route is not available right now. Try external navigation.',
      );
    }
    final first = (body['routes'] as List).first;
    final geometry = first is Map<String, dynamic> ? first['geometry'] : null;
    final rawCoordinates = geometry is Map<String, dynamic>
        ? geometry['coordinates']
        : null;
    final distance = first is Map<String, dynamic> ? first['distance'] : null;
    final duration = first is Map<String, dynamic> ? first['duration'] : null;
    if (rawCoordinates is! List ||
        rawCoordinates.length < 2 ||
        distance is! num ||
        duration is! num ||
        !distance.isFinite ||
        !duration.isFinite ||
        distance < 0 ||
        duration < 0) {
      throw const CareLocatorException(
        'The route service returned invalid directions. Try external navigation.',
      );
    }
    final points = <({double latitude, double longitude})>[];
    for (final coordinate in rawCoordinates) {
      if (coordinate is! List ||
          coordinate.length < 2 ||
          coordinate[0] is! num ||
          coordinate[1] is! num) {
        throw const CareLocatorException(
          'The route service returned invalid directions. Try external navigation.',
        );
      }
      final longitude = (coordinate[0] as num).toDouble();
      final latitude = (coordinate[1] as num).toDouble();
      if (!latitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          !longitude.isFinite ||
          longitude < -180 ||
          longitude > 180) {
        throw const CareLocatorException(
          'The route service returned invalid directions. Try external navigation.',
        );
      }
      points.add((latitude: latitude, longitude: longitude));
    }
    return CareRoute(
      points: points,
      distanceMeters: distance.toDouble(),
      durationSeconds: duration.toDouble(),
    );
  }

  Future<void> reportMatCareFacility({
    required String facilityId,
    required String category,
    required String details,
  }) async {
    _validateBaseUrl();
    final match = RegExp(
      r'^matcare-([0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})$',
      caseSensitive: false,
    ).firstMatch(facilityId);
    if (match == null) {
      throw const CareLocatorException('This MatCare facility id is invalid.');
    }
    final trimmedDetails = details.trim();
    if (trimmedDetails.length < 10 || trimmedDetails.length > 1000) {
      throw const CareLocatorException(
        'Add 10 to 1000 characters describing the listing issue.',
      );
    }

    final uri = Uri.parse(baseUrl)
        .resolve('/api/healthcare/$facilityId/report');
    final abort = Completer<void>();
    try {
      final request =
          http.AbortableRequest('POST', uri, abortTrigger: abort.future)
            ..headers.addAll(const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            });
      request.body = jsonEncode({
        'category': category,
        'details': trimmedDetails,
      });
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              if (!abort.isCompleted) abort.complete();
              throw TimeoutException('Listing report timed out.');
            },
          );
      final body = _json(response);
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          body['success'] != true) {
        throw CareLocatorException(_errorMessage(body));
      }
    } on CareLocatorException {
      rethrow;
    } on TimeoutException {
      if (!abort.isCompleted) abort.complete();
      throw const CareLocatorException(
        'The report could not be sent in time. Check your connection and try again.',
      );
    } on Exception {
      throw const CareLocatorException(
        'The report could not be sent. Check your connection and try again.',
      );
    }
  }

  void _validateBaseUrl() {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
      throw const CareLocatorException(
        'Care search is not configured. Set MATCARE_API_BASE_URL to the '
        'MatCare API.',
      );
    }
    if (kReleaseMode &&
        (uri.scheme != 'https' ||
            uri.host == 'localhost' ||
            uri.host == '127.0.0.1' ||
            uri.host == '::1')) {
      throw const CareLocatorException(
        'Care search requires a secure HTTPS API URL in release builds.',
      );
    }
  }

  void _validateLocation(double latitude, double longitude) {
    if (!latitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        !longitude.isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw const CareLocatorException(
        'A valid map location is required to search or plan a route.',
      );
    }
  }

  Map<String, dynamic> _json(http.Response response) {
    try {
      final value = jsonDecode(response.body);
      return value is Map<String, dynamic> ? value : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  String _errorMessage(Map<String, dynamic> body) {
    final error = body['error'];
    return error is Map<String, dynamic>
        ? error['message']?.toString() ?? 'Facility search failed.'
        : 'Facility search failed.';
  }
}

class CareLocatorException implements Exception {
  const CareLocatorException(this.message);
  final String message;
  @override
  String toString() => message;
}

extension CareFacilityJson on CareFacility {
  static CareFacility? tryFromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final rawLatitude = json['latitude'];
    final rawLongitude = json['longitude'];
    if (id is! String ||
        id.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty ||
        rawLatitude is! num ||
        rawLongitude is! num) {
      return null;
    }
    final latitude = rawLatitude.toDouble();
    final longitude = rawLongitude.toDouble();
    if (!latitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        !longitude.isFinite ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }
    final type = switch (json['type']?.toString()) {
      'hospital' => CareFacilityType.hospital,
      'clinic' => CareFacilityType.clinic,
      'maternity' => CareFacilityType.maternityClinic,
      'pharmacy' => CareFacilityType.pharmacy,
      'doctor' => CareFacilityType.doctor,
      _ => null,
    };
    if (type == null) return null;
    final rawServices = json['services'];
    return CareFacility(
      id: id,
      name: name.trim(),
      type: type,
      address:
          json['address'] is String &&
              (json['address'] as String).trim().isNotEmpty
          ? (json['address'] as String).trim()
          : 'Address not provided',
      latitude: latitude,
      longitude: longitude,
      source: json['source'] is String
          ? json['source'] as String
          : 'OpenStreetMap',
      lastUpdated:
          DateTime.tryParse(json['lastUpdated']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      verified: json['verified'] is bool && json['verified'] as bool,
      phone: json['phone'] is String ? json['phone'] as String : null,
      services: rawServices is List
          ? rawServices.whereType<String>().toList()
          : const [],
    );
  }
}

String categoryApiValue(CareFacilityType? type) => switch (type) {
  CareFacilityType.hospital => 'hospital',
  CareFacilityType.clinic => 'clinic',
  CareFacilityType.maternityClinic => 'maternity',
  CareFacilityType.pharmacy => 'pharmacy',
  CareFacilityType.doctor => 'doctor',
  _ => '',
};
