import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:flutter_application_2/models/care_facility.dart';
import 'package:flutter_application_2/screens/find_care_screen.dart';
import 'package:flutter_application_2/services/care_locator_repository.dart';

class _FakeLocator extends CareLocatorRepository {
  _FakeLocator();
  @override
  Future<List<CareFacility>> search({
    required double latitude,
    required double longitude,
    String query = '',
    String? category,
    int radiusMeters = 10000,
  }) async => [
    CareFacility(
      id: 'osm-n1',
      name: 'Central Hospital',
      type: CareFacilityType.hospital,
      address: 'Nairobi',
      latitude: -1.29,
      longitude: 36.82,
      source: 'OpenStreetMap',
      lastUpdated: DateTime.utc(2026),
      verified: false,
    ),
  ];
}

class _DeniedGeolocator extends GeolocatorPlatform {
  bool requestCalled = false;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;

  @override
  Future<LocationPermission> requestPermission() async {
    requestCalled = true;
    return LocationPermission.deniedForever;
  }
}

void main() {
  test(
    'facility search sends coarse map coordinates and decodes OSM results',
    () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/healthcare/search');
        expect(request.url.queryParameters['lat'], '-1.286');
        expect(request.url.queryParameters['lon'], '36.817');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'facilities': [
                {
                  'id': 'osm-n9',
                  'name': 'Maternity Clinic',
                  'type': 'maternity',
                  'address': 'Nairobi',
                  'latitude': -1.29,
                  'longitude': 36.82,
                  'source': 'OpenStreetMap',
                  'verified': false,
                },
              ],
            },
          }),
          200,
        );
      });
      final repository = CareLocatorRepository(
        client: client,
        baseUrl: 'https://matcare.example',
      );
      final facilities = await repository.search(
        latitude: -1.2864,
        longitude: 36.8172,
        query: 'maternity',
      );
      expect(facilities.single.type, CareFacilityType.maternityClinic);
      expect(facilities.single.verified, isFalse);
      client.close();
    },
  );

  test(
    'OSRM route preview parses road geometry, distance, and duration',
    () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'router.project-osrm.org');
        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              {
                'distance': 1234,
                'duration': 600,
                'geometry': {
                  'coordinates': [
                    [36.81, -1.30],
                    [36.82, -1.29],
                  ],
                },
              },
            ],
          }),
          200,
        );
      });
      final route = await CareLocatorRepository(client: client)
          .route(fromLat: -1.30, fromLon: 36.81, toLat: -1.29, toLon: 36.82);
      expect(route.distanceMeters, 1234);
      expect(route.durationSeconds, 600);
      expect(route.points.first.latitude, -1.30);
      client.close();
    },
  );

  test('route service errors remain recoverable locator exceptions', () async {
    final client = MockClient(
      (_) async => http.Response('{"code":"NoRoute","routes":[]}', 200),
    );
    await expectLater(
      CareLocatorRepository(client: client)
          .route(fromLat: 0, fromLon: 0, toLat: 1, toLon: 1),
      throwsA(isA<CareLocatorException>()),
    );
    client.close();
  });

  testWidgets(
    'locator shows facility results, data source, and emergency entry point',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: FindCareScreen(repository: _FakeLocator())),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.text('Find Care'), findsOneWidget);
      expect(find.text('Central Hospital'), findsWidgets);
      expect(find.textContaining('OpenStreetMap'), findsOneWidget);
      expect(find.byTooltip('Emergency help'), findsOneWidget);
    },
  );

  testWidgets(
    'facility category filters are available and map/list view can switch',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: FindCareScreen(repository: _FakeLocator())),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.text('Pharmacy'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.list_alt));
      await tester.pump();
      expect(find.byIcon(Icons.list_alt), findsOneWidget);
    },
  );

  testWidgets('location permission is requested only after the user asks', (
    tester,
  ) async {
    final originalPlatform = GeolocatorPlatform.instance;
    final fakePlatform = _DeniedGeolocator();
    GeolocatorPlatform.instance = fakePlatform;
    addTearDown(() => GeolocatorPlatform.instance = originalPlatform);

    await tester.pumpWidget(
      MaterialApp(home: FindCareScreen(repository: _FakeLocator())),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(fakePlatform.requestCalled, isFalse);
    await tester.tap(find.byTooltip('Use my current location'));
    await tester.pump();
    expect(fakePlatform.requestCalled, isTrue);
    expect(
      find.textContaining('Location permission is needed only'),
      findsOneWidget,
    );
  });

  testWidgets(
    'map renders a facility marker and visible OpenStreetMap attribution',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox.expand(
            child: FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(-1.2864, 36.8172),
                initialZoom: 12,
              ),
              children: [
                MarkerLayer(
                  markers: [
                    Marker(
                      point: const LatLng(-1.29, 36.82),
                      width: 120,
                      height: 32,
                      child: const Text('Hospital marker'),
                    ),
                  ],
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Attributions'));
      await tester.pump();
      expect(find.text('Hospital marker'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    },
  );
}
