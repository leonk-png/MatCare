import 'dart:async';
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
  _FakeLocator({this.results});

  final List<CareFacility>? results;
  String? lastCategory;
  final List<String?> requestedCategories = [];

  @override
  Future<List<CareFacility>> search({
    required double latitude,
    required double longitude,
    String query = '',
    String? category,
    int radiusMeters = 10000,
  }) async {
    lastCategory = category;
    requestedCategories.add(category);
    return results ??
        [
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
            phone: '+254700000000',
          ),
        ];
  }
}

class _FailingLocator extends CareLocatorRepository {
  @override
  Future<List<CareFacility>> search({
    required double latitude,
    required double longitude,
    String query = '',
    String? category,
    int radiusMeters = 10000,
  }) async => throw const CareLocatorException('Directory is unavailable.');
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

class _AbortObservingClient extends http.BaseClient {
  _AbortObservingClient(this.abortObserved);

  final Completer<void> abortObserved;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final abortTrigger = (request as http.Abortable).abortTrigger!;
    abortTrigger.then((_) => abortObserved.complete());
    return Completer<http.StreamedResponse>().future;
  }
}

void main() {
  test(
    'MatCare listing report sends only issue category and user description',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.path,
          '/api/healthcare/matcare-123e4567-e89b-42d3-a456-426614174000/report',
        );
        expect(request.headers['content-type'], 'application/json');
        expect(jsonDecode(request.body), {
          'category': 'incorrect_phone',
          'details': 'The phone number is disconnected.',
        });
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'received': true},
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });
      await CareLocatorRepository(
        client: client,
        baseUrl: 'https://api.matcare.example',
      ).reportMatCareFacility(
        facilityId: 'matcare-123e4567-e89b-42d3-a456-426614174000',
        category: 'incorrect_phone',
        details: '  The phone number is disconnected.  ',
      );
    },
  );

  test(
    'MatCare report rejects non-curated IDs before making a request',
    () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('{}', 200);
      });
      await expectLater(
        CareLocatorRepository(
          client: client,
          baseUrl: 'https://api.matcare.example',
        ).reportMatCareFacility(
          facilityId: 'osm-n123',
          category: 'other',
          details: 'This listing is incorrect.',
        ),
        throwsA(isA<CareLocatorException>()),
      );
      expect(requests, 0);
    },
  );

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
                {
                  'id': 'osm-bad-coordinate',
                  'name': 'Facility with invalid coordinates',
                  'type': 'hospital',
                  'latitude': 91,
                  'longitude': 36.82,
                },
                {
                  'id': 'osm-missing-coordinate',
                  'name': 'Facility without coordinates',
                  'type': 'clinic',
                  'longitude': 36.82,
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
      expect(facilities, hasLength(1));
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

  test('malformed route geometry is reported as a recoverable error', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'code': 'Ok',
          'routes': [
            {
              'distance': 1200,
              'duration': 600,
              'geometry': {
                'coordinates': [
                  [36.81, -1.30],
                  ['invalid', -1.29],
                ],
              },
            },
          ],
        }),
        200,
      ),
    );
    await expectLater(
      CareLocatorRepository(client: client)
          .route(fromLat: -1.30, fromLon: 36.81, toLat: -1.29, toLon: 36.82),
      throwsA(isA<CareLocatorException>()),
    );
    client.close();
  });

  test(
    'facility search aborts its request when the deadline expires',
    () async {
      final abortObserved = Completer<void>();
      final client = _AbortObservingClient(abortObserved);
      final repository = CareLocatorRepository(
        client: client,
        baseUrl: 'https://matcare.example',
        searchTimeout: const Duration(milliseconds: 10),
      );

      await expectLater(
        repository.search(latitude: -1.28, longitude: 36.81),
        throwsA(isA<CareLocatorException>()),
      );
      await abortObserved.future.timeout(const Duration(seconds: 1));
      client.close();
    },
  );

  test('route preview aborts its request when the deadline expires', () async {
    final abortObserved = Completer<void>();
    final client = _AbortObservingClient(abortObserved);
    final repository = CareLocatorRepository(
      client: client,
      routeTimeout: const Duration(milliseconds: 10),
    );

    await expectLater(
      repository.route(
        fromLat: -1.30,
        fromLon: 36.81,
        toLat: -1.29,
        toLon: 36.82,
      ),
      throwsA(isA<CareLocatorException>()),
    );
    await abortObserved.future.timeout(const Duration(seconds: 1));
    client.close();
  });

  test(
    'invalid locations and out-of-range search radii are rejected locally',
    () async {
      final client = MockClient((_) async {
        fail('Invalid input should not make a network request.');
      });
      final repository = CareLocatorRepository(
        client: client,
        baseUrl: 'https://matcare.example',
      );
      await expectLater(
        repository.search(latitude: double.nan, longitude: 36.8),
        throwsA(isA<CareLocatorException>()),
      );
      await expectLater(
        repository.search(latitude: -1.2, longitude: 36.8, radiusMeters: 30000),
        throwsA(isA<CareLocatorException>()),
      );
      await expectLater(
        repository.route(fromLat: -1.2, fromLon: 36.8, toLat: 95, toLon: 36.9),
        throwsA(isA<CareLocatorException>()),
      );
      client.close();
    },
  );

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
      expect(find.text('1 facility'), findsOneWidget);
      expect(find.textContaining('not emergency dispatch'), findsNothing);
      expect(find.byTooltip('Emergency help'), findsOneWidget);
      expect(find.byKey(const ValueKey('find-care-map')), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    },
  );

  testWidgets(
    'map is the default and multiple filters live in the filter sheet',
    (tester) async {
      final repository = _FakeLocator();
      await tester.pumpWidget(
        MaterialApp(home: FindCareScreen(repository: repository)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.text('Pharmacy'), findsNothing);
      expect(find.text('Maternity clinic'), findsNothing);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {true},
      );
      await tester.tap(find.byTooltip('Filter facilities'));
      await tester.pump();
      expect(find.text('All'), findsOneWidget);
      await tester.tap(find.text('More'));
      await tester.pump();
      await tester.tap(find.text('Doctor'));
      await tester.tap(find.text('Pharmacy'));
      await tester.tap(find.text('Apply filters'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        repository.requestedCategories,
        containsAll(['doctor', 'pharmacy']),
      );
      expect(find.byTooltip('2 active filters'), findsOneWidget);
    },
  );

  testWidgets('failed search keeps filters and offers retry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: FindCareScreen(repository: _FailingLocator())),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.byTooltip('Filter facilities'), findsOneWidget);
    expect(find.text('Directory is unavailable.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No facilities found nearby.'), findsNothing);
  });

  testWidgets('map layout fits small and standard phone heights', (
    tester,
  ) async {
    addTearDown(() async => tester.binding.setSurfaceSize(null));
    for (final size in [
      const Size(320, 640),
      const Size(375, 812),
      const Size(430, 932),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(home: FindCareScreen(repository: _FakeLocator())),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(tester.takeException(), isNull, reason: 'viewport: $size');
      final mapSize = tester.getSize(
        find.byKey(const ValueKey('find-care-map')),
      );
      expect(mapSize.height, greaterThan(size.height * 0.35));
      expect(mapSize.width, closeTo(size.width, 2));
    }
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('empty results are distinct from a failed request', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FindCareScreen(repository: _FakeLocator(results: const [])),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('No facilities found nearby.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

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
