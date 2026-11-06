import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/care_facility.dart';
import '../services/care_locator_repository.dart';
import '../theme/app_theme.dart';

const _nairobi = LatLng(-1.2864, 36.8172);
const _mapStyle = String.fromEnvironment(
  'OPENFREEMAP_STYLE_URL',
  defaultValue: 'https://tiles.openfreemap.org/styles/liberty',
);

class FindCareScreen extends StatefulWidget {
  const FindCareScreen({super.key, this.repository});
  final CareLocatorRepository? repository;
  @override
  State<FindCareScreen> createState() => _FindCareScreenState();
}

class _FindCareScreenState extends State<FindCareScreen> {
  final _mapController = MapController();
  final _search = TextEditingController();
  late final CareLocatorRepository _repository =
      widget.repository ?? CareLocatorRepository();
  late final Future<vt.Style> _style = vt.StyleReader(uri: _mapStyle).read();
  LatLng _center = _nairobi;
  LatLng? _deviceLocation;
  List<CareFacility> _facilities = const [];
  CareFacilityType? _filter;
  CareFacility? _selected;
  CareRoute? _route;
  bool _loading = false;
  bool _routeLoading = false;
  bool _mapVisible = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    unawaited(_style.then((style) => style.dispose(), onError: (Object _) {}));
    _search.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await _repository.search(
        latitude: _center.latitude,
        longitude: _center.longitude,
        query: _search.text,
        category: _filter == null ? null : categoryApiValue(_filter),
        radiusMeters: 10000,
      );
      if (mounted) {
        setState(() {
          _facilities = values;
          _loading = false;
          _selected = null;
          _route = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is CareLocatorException ? error.message : 'Could not load facilities. Check your connection and try again.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _useLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _message('Turn on location services to find care nearby.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message(
          'Location permission is needed only to search around you. You can still explore the map.',
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      setState(() {
        _deviceLocation = LatLng(position.latitude, position.longitude);
        _center = _deviceLocation!;
      });
      _mapController.move(_center, 13);
      await _load();
    } catch (_) {
      _message('Could not get your location. You can search the map manually.');
    }
  }

  Future<void> _makeRoute(CareFacility facility) async {
    setState(() {
      _routeLoading = true;
      _route = null;
      _selected = facility;
    });
    try {
      final route = await _repository.route(
        fromLat: _origin.latitude,
        fromLon: _origin.longitude,
        toLat: facility.latitude,
        toLon: facility.longitude,
      );
      if (mounted) {
        setState(() {
          _route = route;
          _routeLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _routeLoading = false);
        _message(
          error is CareLocatorException
              ? error.message
              : 'A route is not available right now.',
        );
      }
    }
  }

  Future<void> _externalNavigation(CareFacility facility) async {
    final uri = Uri.https('www.openstreetmap.org', '/directions', {
      'engine': 'fossgis_osrm_car',
      'route':
          '${_origin.latitude},${_origin.longitude};${facility.latitude},${facility.longitude}',
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      _message('Could not open a navigation app.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MatCareTheme.background,
    body: SafeArea(
      child: Column(
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _load(),
                    style: MatCareTheme.inputText,
                    decoration: MatCareTheme.inputDecoration(
                      hint: 'Search hospitals, clinics or pharmacies',
                      prefix: const Icon(Icons.search),
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _useLocation,
                  tooltip: 'Use my current location',
                  icon: const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _filters(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Showing facilities within 10 km of ${_center == _nairobi ? 'Nairobi' : 'your selected area'}',
                    style: MatCareTheme.captionText,
                  ),
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, icon: Icon(Icons.map_outlined)),
                    ButtonSegment(value: false, icon: Icon(Icons.list_alt)),
                  ],
                  selected: {_mapVisible},
                  onSelectionChanged: (v) =>
                      setState(() => _mapVisible = v.first),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _errorView()
                : _content(),
          ),
        ],
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
    child: Row(
      children: [
        const Icon(
          Icons.health_and_safety_outlined,
          color: MatCareTheme.blushPink,
          size: 29,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Find Care',
                style: MatCareTheme.headlineWhite(fontSize: 26),
              ),
              Text(
                'Hospitals, maternity care and pharmacies',
                style: MatCareTheme.captionText,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Emergency help',
          onPressed: () => Navigator.of(context).pushNamed('/sos'),
          icon: const Icon(
            Icons.emergency_outlined,
            color: MatCareTheme.emergency,
          ),
        ),
      ],
    ),
  );
  Widget _filters() => SizedBox(
    height: 42,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        _chip('All', null),
        ...CareFacilityType.values.take(5).map((t) => _chip(t.label, t)),
      ],
    ),
  );
  Widget _chip(String label, CareFacilityType? type) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(
      label: Text(label),
      selected: _filter == type,
      onSelected: (_) {
        setState(() => _filter = type);
        _load();
      },
    ),
  );

  Widget _content() {
    if (_facilities.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_searching,
              size: 42,
              color: MatCareTheme.blushPink,
            ),
            const SizedBox(height: 8),
            Text(
              'No facilities found in this area.',
              style: MatCareTheme.bodyText,
            ),
            TextButton(
              onPressed: _useLocation,
              child: const Text('Search near me'),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        if (_mapVisible)
          Expanded(flex: 6, child: _map())
        else
          const SizedBox.shrink(),
        if (_mapVisible) const SizedBox(height: 8),
        Expanded(
          flex: _mapVisible ? 4 : 10,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: _facilities.length,
            itemBuilder: (_, i) => _facilityCard(_facilities[i]),
          ),
        ),
      ],
    );
  }

  Widget _map() => FutureBuilder<vt.Style>(
    future: _style,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _mapError('Map style unavailable. Check your connection.');
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final style = snapshot.data!;
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _center,
                initialZoom: 12,
                minZoom: 3,
                maxZoom: 19,
                onTap: (_, _) => setState(() => _selected = null),
                onPositionChanged: (position, _) {
                  _center = position.center;
                },
              ),
              children: [
                vt.VectorTileLayer(
                  theme: style.theme,
                  tileProviders: style.providers,
                  rasterSources: style.rasterSources,
                  sprites: style.sprites,
                  glyphs: style.glyphs,
                  diskCacheMaximumSizeInBytes: 40 * 1024 * 1024,
                  diskCacheTtl: const Duration(days: 14),
                  memoryCacheMaxBytes: 20 * 1024 * 1024,
                ),
                if (_route != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _route!.points
                            .map((p) => LatLng(p.latitude, p.longitude))
                            .toList(),
                        color: MatCareTheme.primaryPink,
                        strokeWidth: 5,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: _facilities
                      .map(
                        (f) => Marker(
                          point: LatLng(f.latitude, f.longitude),
                          width: 42,
                          height: 48,
                          child: IconButton(
                            tooltip: f.name,
                            onPressed: () => setState(() => _selected = f),
                            icon: Icon(
                              Icons.location_on,
                              size: 38,
                              color: _selected?.id == f.id
                                  ? MatCareTheme.emergency
                                  : MatCareTheme.primaryPink,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                if (_deviceLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _deviceLocation!,
                        width: 20,
                        height: 20,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(
                              BorderSide(color: Colors.white, width: 3),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                RichAttributionWidget(
                  attributions: [
                    ...style.attributions.map(
                      (attribution) => TextSourceAttribution(
                        attribution.text,
                        prependCopyright: false,
                      ),
                    ),
                    TextSourceAttribution(
                      'OpenStreetMap contributors',
                      onTap: () => launchUrl(
                        Uri.https('www.openstreetmap.org', '/copyright'),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Column(
                children: [
                  FloatingActionButton.small(
                    heroTag: 'zoom_in',
                    onPressed: () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1,
                    ),
                    child: const Icon(Icons.add),
                  ),
                  const SizedBox(height: 6),
                  FloatingActionButton.small(
                    heroTag: 'zoom_out',
                    onPressed: () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1,
                    ),
                    child: const Icon(Icons.remove),
                  ),
                  const SizedBox(height: 6),
                  FloatingActionButton.small(
                    heroTag: 'recenter',
                    onPressed: _useLocation,
                    child: const Icon(Icons.my_location),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: FilledButton.icon(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Search this area'),
              ),
            ),
            if (_selected != null)
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: _selectedMapCard(_selected!),
              ),
          ],
        ),
      );
    },
  );

  LatLng get _origin => _deviceLocation ?? _center;

  Widget _selectedMapCard(CareFacility f) => Card(
    color: MatCareTheme.cardSurface,
    child: ListTile(
      dense: true,
      title: Text(
        f.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white),
      ),
      subtitle: Text(
        _route == null
            ? '${f.type.label} · ${_distance(f)}'
            : 'Route ${(_route!.distanceMeters / 1000).toStringAsFixed(1)} km · about ${(_route!.durationSeconds / 60).round()} min (estimate)',
        style: MatCareTheme.captionText,
      ),
      trailing: IconButton(
        onPressed: () => _details(f),
        icon: const Icon(Icons.info_outline),
      ),
    ),
  );
  Widget _mapError(String message) =>
      Center(child: Text(message, style: MatCareTheme.captionText));
  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off, size: 42, color: MatCareTheme.secondaryText),
          const SizedBox(height: 10),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: MatCareTheme.bodyText,
          ),
          TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
  Widget _facilityCard(CareFacility f) => Card(
    color: MatCareTheme.cardSurface,
    child: ListTile(
      onTap: () {
        setState(() => _selected = f);
        _details(f);
      },
      leading: Icon(_facilityIcon(f.type), color: MatCareTheme.blushPink),
      title: Text(
        f.name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        '${f.type.label} · ${_distance(f)}\n${f.address}\n${f.source}${f.verified ? ' · MatCare verified' : ' · Not verified'}',
        style: MatCareTheme.captionText,
      ),
      isThreeLine: true,
      trailing: IconButton(
        tooltip: 'Show route',
        onPressed: () => _makeRoute(f),
        icon: const Icon(Icons.directions_outlined),
      ),
    ),
  );
  String _distance(CareFacility f) {
    final meters = Geolocator.distanceBetween(
      _origin.latitude,
      _origin.longitude,
      f.latitude,
      f.longitude,
    );
    return meters < 1000
        ? '${meters.round()} m away'
        : '${(meters / 1000).toStringAsFixed(1)} km away';
  }

  IconData _facilityIcon(CareFacilityType type) => switch (type) {
    CareFacilityType.hospital => Icons.local_hospital_outlined,
    CareFacilityType.maternityClinic => Icons.child_friendly_outlined,
    CareFacilityType.pharmacy => Icons.local_pharmacy_outlined,
    CareFacilityType.doctor => Icons.medical_services_outlined,
    _ => Icons.medical_services_outlined,
  };

  void _details(CareFacility f) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: MatCareTheme.cardSurface,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.name, style: MatCareTheme.headlineWhite(fontSize: 22)),
            const SizedBox(height: 6),
            Text(
              '${f.type.label} · ${_distance(f)}',
              style: const TextStyle(color: MatCareTheme.blushPink),
            ),
            const SizedBox(height: 12),
            Text(f.address, style: MatCareTheme.bodyText),
            const SizedBox(height: 8),
            Text(
              'Source: ${f.source}${f.verified ? ' · Verified by MatCare' : ' · Not verified'}',
              style: MatCareTheme.captionText,
            ),
            if (f.type == CareFacilityType.hospital)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Maternity services are not confirmed by this listing.',
                  style: MatCareTheme.captionText,
                ),
              ),
            if (f.phone != null)
              Text('Phone: ${f.phone}', style: MatCareTheme.bodyText),
            if (_route != null)
              Text(
                'Route preview: ${(_route!.distanceMeters / 1000).toStringAsFixed(1)} km · about ${(_route!.durationSeconds / 60).round()} min (estimate)',
                style: MatCareTheme.captionText,
              ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _routeLoading
                      ? null
                      : () {
                          Navigator.pop(context);
                          _makeRoute(f);
                        },
                  icon: _routeLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.route),
                  label: const Text('Preview route'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _externalNavigation(f),
                  icon: const Icon(Icons.navigation_outlined),
                  label: const Text('Navigate'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }
}
