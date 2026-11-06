import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/care_facility.dart';

// Wrangler's documented local address keeps the locator usable during local
// development without requiring an extra Flutter define. Override this for a
// deployed Worker with --dart-define=MATCARE_API_BASE_URL=https://... .
const _apiBaseUrl = String.fromEnvironment(
  'MATCARE_API_BASE_URL',
  defaultValue: 'http://localhost:8787',
);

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
  CareLocatorRepository({http.Client? client, this.baseUrl = _apiBaseUrl})
    : _client = client ?? http.Client();
  final http.Client _client;
  final String baseUrl;

  Future<List<CareFacility>> search({
    required double latitude,
    required double longitude,
    String query = '',
    String? category,
    int radiusMeters = 10000,
  }) async {
    if (baseUrl.isEmpty) {
      throw const CareLocatorException('Care locator API is not configured.');
    }
    final path = query.trim().isEmpty ? 'nearby' : 'search';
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
            if (query.trim().isNotEmpty) 'q': query.trim(),
            'category': ?category,
          },
        );
    late final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 25));
    } on Exception catch (error) {
      throw CareLocatorException(
        'The care directory could not be reached. Check your connection and '
        'try again. If you are running MatCare locally, start the API with '
        '`npm run dev` from the backend folder. ($error)',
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
        .map(CareFacilityJson.fromJson)
        .toList();
  }

  Future<CareRoute> route({
    required double fromLat,
    required double fromLon,
    required double toLat,
    required double toLon,
  }) async {
    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/$fromLon,$fromLat;$toLon,$toLat',
      {'overview': 'full', 'geometries': 'geojson', 'alternatives': 'false'},
    );
    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 20));
    final body = _json(response);
    if (response.statusCode != 200 ||
        body['code'] != 'Ok' ||
        body['routes'] is! List ||
        (body['routes'] as List).isEmpty) {
      throw const CareLocatorException(
        'A route is not available right now. Try external navigation.',
      );
    }
    final first = (body['routes'] as List).first as Map<String, dynamic>;
    final coords =
        ((first['geometry'] as Map<String, dynamic>)['coordinates'] as List)
            .whereType<List>()
            .where((p) => p.length >= 2);
    return CareRoute(
      points: coords
          .map(
            (p) => (
              latitude: (p[1] as num).toDouble(),
              longitude: (p[0] as num).toDouble(),
            ),
          )
          .toList(),
      distanceMeters: (first['distance'] as num).toDouble(),
      durationSeconds: (first['duration'] as num).toDouble(),
    );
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
  static CareFacility fromJson(Map<String, dynamic> json) {
    final type = switch (json['type']?.toString()) {
      'hospital' => CareFacilityType.hospital,
      'clinic' => CareFacilityType.clinic,
      'maternity' => CareFacilityType.maternityClinic,
      'pharmacy' => CareFacilityType.pharmacy,
      'doctor' => CareFacilityType.doctor,
      _ => CareFacilityType.clinic,
    };
    return CareFacility(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed facility',
      type: type,
      address: json['address']?.toString() ?? 'Address not provided',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      source: json['source']?.toString() ?? 'OpenStreetMap',
      lastUpdated:
          DateTime.tryParse(json['lastUpdated']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      verified: json['verified'] == true,
      phone: json['phone']?.toString(),
      services: const [],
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
