import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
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
  LatLng? _resultsCenter;
  LatLng? _deviceLocation;
  List<CareFacility> _facilities = const [];
  CareFacilityType? _filter;
  CareFacility? _selected;
  CareRoute? _route;
  bool _loading = false;
  bool _routeLoading = false;
  bool _mapVisible = false;
  bool _mapSearchPending = false;
  String? _error;
  int _searchRequest = 0;

  String _t(String english, String kiswahili) =>
      context.l10n.text(english, kiswahili);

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
    final request = ++_searchRequest;
    final center = _center;
    final query = _search.text.trim();
    final category = _filter == null ? null : categoryApiValue(_filter);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await _repository.search(
        latitude: center.latitude,
        longitude: center.longitude,
        query: query,
        category: category,
        radiusMeters: 10000,
      );
      if (mounted && request == _searchRequest) {
        final sortedValues = [...values]
          ..sort((a, b) {
            final aDistance = Geolocator.distanceBetween(
              center.latitude,
              center.longitude,
              a.latitude,
              a.longitude,
            );
            final bDistance = Geolocator.distanceBetween(
              center.latitude,
              center.longitude,
              b.latitude,
              b.longitude,
            );
            return aDistance.compareTo(bDistance);
          });
        setState(() {
          _facilities = sortedValues;
          _resultsCenter = center;
          _loading = false;
          _selected = null;
          _route = null;
          _mapSearchPending = false;
        });
      }
    } catch (error) {
      if (mounted && request == _searchRequest) {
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
        _message(
          _t(
            'Turn on location services to find care nearby.',
            'Washa huduma za eneo ili kupata vituo vya afya vilivyo karibu.',
          ),
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message(
          _t(
            'Location permission is needed only to search around you. You can still explore the map.',
            'Ruhusa ya eneo inahitajika tu ili kutafuta huduma zilizo karibu nawe. Bado unaweza kuvinjari ramani.',
          ),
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
        _mapSearchPending = false;
      });
      if (_mapVisible) _mapController.move(_center, 13);
      await _load();
    } catch (_) {
      _message(
        _t(
          'Could not get your location. You can search the map manually.',
          'Imeshindwa kupata eneo lako. Unaweza kutafuta kwenye ramani mwenyewe.',
        ),
      );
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
        fromLat: _center.latitude,
        fromLon: _center.longitude,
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
              : _t(
                  'A route is not available right now.',
                  'Njia haipatikani kwa sasa.',
                ),
        );
      }
    }
  }

  Future<void> _externalNavigation(CareFacility facility) async {
    final uri = Uri.https('www.openstreetmap.org', '/directions', {
      'engine': 'fossgis_osrm_car',
      'route':
          '${_center.latitude},${_center.longitude};${facility.latitude},${facility.longitude}',
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      _message(
        _t(
          'Could not open a navigation app.',
          'Imeshindwa kufungua programu ya maelekezo ya njia.',
        ),
      );
    }
  }

  Future<void> _callFacility(CareFacility facility) async {
    final phone = facility.phone?.trim();
    if (phone == null || phone.isEmpty) return;
    final launched = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!launched && mounted) {
      _message(
        _t(
          'Could not open the phone app.',
          'Imeshindwa kufungua programu ya simu.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MatCareTheme.pageColor(context),
    body: SafeArea(
      child: Column(
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: MatCareTheme.secondarySurfaceColor(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: MatCareTheme.borderColor(context)
                            .withValues(alpha: 0.7),
                      ),
                    ),
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _load(),
                      style: TextStyle(
                        color: MatCareTheme.textColor(context),
                        fontSize: 13.5,
                      ),
                      decoration: InputDecoration(
                        hintText: _t(
                          'Search hospitals, clinics or pharmacies',
                          'Tafuta hospitali, kliniki au maduka ya dawa',
                        ),
                        hintStyle: TextStyle(
                          color: MatCareTheme.mutedColor(context),
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: MatCareTheme.primaryPink,
                          size: 20,
                        ),
                        suffixIcon: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _search,
                          builder: (context, value, _) => value.text.isEmpty
                              ? const SizedBox.shrink()
                              : IconButton(
                                  icon: Icon(
                                    Icons.clear_rounded,
                                    size: 18,
                                    color: MatCareTheme.mutedColor(context),
                                  ),
                                  onPressed: () {
                                    _search.clear();
                                    _load();
                                  },
                                ),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: MatCareTheme.primaryPink.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: MatCareTheme.primaryPink.withValues(alpha: 0.35),
                    ),
                  ),
                  child: IconButton(
                    onPressed: _useLocation,
                    tooltip: _t(
                      'Use my current location',
                      'Tumia eneo langu la sasa',
                    ),
                    icon: const Icon(
                      Icons.my_location_rounded,
                      color: MatCareTheme.primaryPink,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _filters(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _loading && _facilities.isEmpty
                            ? _t(
                                'Finding nearby care…',
                                'Inatafuta vituo vya afya vilivyo karibu…',
                              )
                            : '${_facilities.length} ${_facilities.length == 1 ? _t('facility', 'kituo cha afya') : _t('facilities', 'vituo vya afya')}',
                        style: TextStyle(
                          color: MatCareTheme.textColor(context),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            size: 13,
                            color: MatCareTheme.blushPink,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              _resultsCenter == null ||
                                      _resultsCenter == _nairobi
                                  ? _t(
                                      'Within 10 km of Nairobi',
                                      'Ndani ya kilomita 10 kutoka Nairobi',
                                    )
                                  : _t(
                                      'Within 10 km of your selected area',
                                      'Ndani ya kilomita 10 kutoka eneo ulilochagua',
                                    ),
                              style: TextStyle(
                                color: MatCareTheme.mutedColor(context)
                                    .withValues(alpha: 0.85),
                                fontSize: 10.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<bool>(
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? MatCareTheme.primaryPink.withValues(alpha: 0.22)
                          : MatCareTheme.secondarySurfaceColor(context),
                    ),
                    foregroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? MatCareTheme.white
                          : MatCareTheme.mutedColor(context),
                    ),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: MatCareTheme.borderColor(context)),
                    ),
                  ),
                  segments: [
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.map_outlined, size: 18),
                      tooltip: _t('Map view', 'Mwonekano wa ramani'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.list_alt, size: 18),
                      tooltip: _t('List view', 'Mwonekano wa orodha'),
                    ),
                  ],
                  selected: {_mapVisible},
                  onSelectionChanged: (v) =>
                      setState(() => _mapVisible = v.first),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _t(
                  'Facility directory only · not emergency dispatch. Tap SOS for urgent help.',
                  'Orodha ya vituo vya afya pekee; si huduma ya dharura. Gusa SOS kupata msaada wa haraka.',
                ),
                style: TextStyle(
                  color: MatCareTheme.mutedColor(context)
                      .withValues(alpha: 0.8),
                  fontSize: 10.5,
                ),
              ),
            ),
          ),
          Expanded(child: _content()),
        ],
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 14, 16, 12),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: MatCareTheme.primaryPink.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: MatCareTheme.primaryPink.withValues(alpha: 0.35),
            ),
          ),
          child: const Center(
            child: Icon(
              Icons.health_and_safety_rounded,
              color: MatCareTheme.primaryPink,
              size: 24,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _t('Find Care', 'Tafuta huduma za afya'),
                style: MatCareTheme.headlineWhite(fontSize: 24)
                    .copyWith(color: MatCareTheme.textColor(context)),
              ),
              const SizedBox(height: 2),
              Text(
                _t(
                  'Hospitals, maternity care and pharmacies',
                  'Hospitali, huduma za uzazi na maduka ya dawa',
                ),
                style: MatCareTheme.captionText.copyWith(
                  color: MatCareTheme.mutedColor(context),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: MatCareTheme.emergency.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: MatCareTheme.emergency.withValues(alpha: 0.40),
            ),
          ),
          child: IconButton(
            tooltip: _t('Emergency help', 'Msaada wa dharura'),
            onPressed: () => Navigator.of(context).pushNamed('/sos'),
            icon: const Icon(
              Icons.emergency_outlined,
              color: MatCareTheme.emergency,
              size: 22,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _filters() {
    final types = <CareFacilityType?>[
      null,
      CareFacilityType.hospital,
      CareFacilityType.maternityClinic,
      CareFacilityType.clinic,
      CareFacilityType.pharmacy,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final type in types) _categoryChip(type, _typeLabel(type)),
          Builder(
            builder: (context) {
              final doctorSelected = _filter == CareFacilityType.doctor;
              return PopupMenuButton<CareFacilityType>(
                tooltip: _t('More facility types', 'Aina nyingine za vituo'),
                onSelected: (type) => _setFilter(type),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: CareFacilityType.doctor,
                    child: Row(
                      children: [
                        Icon(_facilityIcon(CareFacilityType.doctor), size: 18),
                        const SizedBox(width: 8),
                        Text(_t('Doctor', 'Daktari')),
                      ],
                    ),
                  ),
                ],
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: doctorSelected
                          ? MatCareTheme.warning.withValues(alpha: 0.20)
                          : MatCareTheme.secondarySurfaceColor(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: doctorSelected
                            ? MatCareTheme.warning
                            : MatCareTheme.borderColor(context),
                        width: doctorSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          doctorSelected
                              ? _facilityIcon(CareFacilityType.doctor)
                              : Icons.more_horiz_rounded,
                          size: 14,
                          color: doctorSelected
                              ? MatCareTheme.warning
                              : MatCareTheme.mutedColor(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          doctorSelected
                              ? _t('Doctor', 'Daktari')
                              : _t('More', 'Zaidi'),
                          style: TextStyle(
                            color: doctorSelected
                                ? MatCareTheme.white
                                : MatCareTheme.mutedColor(context),
                            fontSize: 12,
                            fontWeight: doctorSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  String _typeLabel(CareFacilityType? type) => switch (type) {
    null => _t('All', 'Vyote'),
    CareFacilityType.hospital => _t('Hospital', 'Hospitali'),
    CareFacilityType.clinic => _t('Clinic', 'Kliniki'),
    CareFacilityType.maternityClinic => _t(
      'Maternity clinic',
      'Kliniki ya uzazi',
    ),
    CareFacilityType.pharmacy => _t('Pharmacy', 'Duka la dawa'),
    CareFacilityType.doctor => _t('Doctor', 'Daktari'),
    CareFacilityType.antenatalCare => _t(
      'Antenatal care',
      'Huduma za kliniki ya wajawazito',
    ),
    CareFacilityType.specialist => _t('Doctor & specialist', 'Daktari bingwa'),
    CareFacilityType.midwife => _t('Midwife', 'Mkunga'),
  };

  Widget _categoryChip(CareFacilityType? type, String label) {
    final isSelected = _filter == type;
    final color = type == null
        ? MatCareTheme.primaryPink
        : _facilityColor(type);
    final icon = type == null ? Icons.apps_rounded : _facilityIcon(type);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _setFilter(type),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.22)
                  : MatCareTheme.secondarySurfaceColor(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? color : MatCareTheme.borderColor(context),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: isSelected ? color : MatCareTheme.mutedColor(context),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? MatCareTheme.white
                        : MatCareTheme.mutedColor(context),
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _setFilter(CareFacilityType? type) {
    if (_filter == type) return;
    setState(() => _filter = type);
    _load();
  }

  Widget _content() {
    if (_loading && _facilities.isEmpty && !_mapVisible) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        if (_error != null && _facilities.isNotEmpty) _errorBanner(),
        if (_loading && _facilities.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        if (_mapVisible) Expanded(flex: 6, child: _map()),
        if (_mapVisible) const SizedBox(height: 8),
        Expanded(
          flex: _mapVisible ? 4 : 10,
          child: _facilities.isEmpty
              ? (_loading
                    ? const Center(child: CircularProgressIndicator())
                    : (_error == null ? _emptyView() : _errorView()))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _facilities.length,
                  itemBuilder: (_, i) => _facilityCard(_facilities[i]),
                ),
        ),
      ],
    );
  }

  Widget _emptyView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.location_searching_rounded,
            size: 38,
            color: MatCareTheme.primaryPink,
          ),
          const SizedBox(height: 12),
          Text(
            _search.text.trim().isEmpty && _filter == null
                ? _t(
                    'No facilities found nearby.',
                    'Hakuna vituo vya afya vilivyopatikana karibu nawe.',
                  )
                : _t(
                    'No facilities match this search.',
                    'Hakuna vituo vya afya vinavyolingana na utafutaji huu.',
                  ),
            textAlign: TextAlign.center,
            style: MatCareTheme.headlineWhite(fontSize: 17)
                .copyWith(color: MatCareTheme.textColor(context)),
          ),
          const SizedBox(height: 6),
          Text(
            _t(
              'Try another search, change the filters, or search near your current location.',
              'Jaribu kutafuta tena, badilisha vichujio, au tafuta karibu na ulipo.',
            ),
            textAlign: TextAlign.center,
            style: MatCareTheme.bodySecondary.copyWith(
              color: MatCareTheme.mutedColor(context),
            ),
          ),
          if (_search.text.isNotEmpty || _filter != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                _search.clear();
                setState(() => _filter = null);
                _load();
              },
              icon: const Icon(Icons.clear_all_rounded, size: 16),
              label: Text(
                _t('Clear search and filters', 'Futa utafutaji na vichujio'),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _errorBanner() => Material(
    color: MatCareTheme.emergency.withValues(alpha: 0.10),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 17,
            color: MatCareTheme.emergency,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _facilities.isEmpty
                  ? _t(
                      'Could not load facilities. ${_error!}',
                      'Imeshindwa kupakia vituo vya afya. ${_error!}',
                    )
                  : _t(
                      'Could not refresh results. Showing the last loaded facilities.',
                      'Imeshindwa kusasisha matokeo. Tunaonyesha vituo vilivyopakiwa awali.',
                    ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: MatCareTheme.textColor(context),
                fontSize: 11,
              ),
            ),
          ),
          TextButton(onPressed: _load, child: Text(_t('Retry', 'Jaribu tena'))),
        ],
      ),
    ),
  );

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
        borderRadius: BorderRadius.circular(20),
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
                onPositionChanged: (position, hasGesture) {
                  _center = position.center;
                  if (hasGesture && !_mapSearchPending && mounted) {
                    setState(() => _mapSearchPending = true);
                  }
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
                          width: 44,
                          height: 50,
                          child: IconButton(
                            tooltip: f.name,
                            onPressed: () => setState(() => _selected = f),
                            icon: Icon(
                              Icons.location_on,
                              size: 40,
                              color: _selected?.id == f.id
                                  ? MatCareTheme.emergency
                                  : _facilityColor(f.type),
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
                        width: 22,
                        height: 22,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF29B6F6),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF29B6F6)
                                    .withValues(alpha: 0.5),
                                blurRadius: 8,
                              ),
                            ],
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
              right: 12,
              top: 12,
              child: Column(
                children: [
                  _mapFab(
                    Icons.add_rounded,
                    _t('Zoom in', 'Vuta karibu'),
                    () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _mapFab(
                    Icons.remove_rounded,
                    _t('Zoom out', 'Vuta mbali'),
                    () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _mapFab(
                    Icons.my_location_rounded,
                    _t('Use my current location', 'Tumia eneo langu la sasa'),
                    _useLocation,
                  ),
                ],
              ),
            ),
            if (_mapSearchPending)
              Positioned(
                left: 12,
                top: 12,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.search_rounded, size: 16),
                  label: Text(
                    _t('Search this area', 'Tafuta eneo hili'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: MatCareTheme.secondarySurfaceColor(context)
                        .withValues(alpha: 0.95),
                    foregroundColor: MatCareTheme.white,
                    side: BorderSide(color: MatCareTheme.borderColor(context)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            if (_selected != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: _selectedMapCard(_selected!),
              ),
          ],
        ),
      );
    },
  );

  Widget _mapFab(IconData icon, String tooltip, VoidCallback onPressed) =>
      Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: MatCareTheme.secondarySurfaceColor(context)
              .withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: MatCareTheme.borderColor(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 6,
            ),
          ],
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          tooltip: tooltip,
          icon: Icon(icon, size: 18, color: MatCareTheme.white),
        ),
      );

  Widget _selectedMapCard(CareFacility f) {
    final color = _facilityColor(f.type);
    return Container(
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Icon(_facilityIcon(f.type), color: color, size: 18),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MatCareTheme.textColor(context),
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _route == null
                            ? '${_typeLabel(f.type)} · ${_distance(f)}'
                            : _t(
                                'Route ${(_route!.distanceMeters / 1000).toStringAsFixed(1)} km · ~${(_route!.durationSeconds / 60).round()} min',
                                'Njia: km ${(_route!.distanceMeters / 1000).toStringAsFixed(1)} · takriban dakika ${(_route!.durationSeconds / 60).round()}',
                              ),
                        style: MatCareTheme.captionText.copyWith(
                          color: MatCareTheme.mutedColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _selected = null),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _details(f),
                    icon: const Icon(Icons.info_outline_rounded, size: 14),
                    label: Text(
                      _t('Details', 'Maelezo'),
                      style: TextStyle(fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MatCareTheme.white,
                      side: BorderSide(
                        color: MatCareTheme.borderColor(context),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _routeLoading ? null : () => _makeRoute(f),
                    icon: _routeLoading
                        ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.directions_rounded, size: 14),
                    label: Text(
                      _t('Route', 'Njia'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: MatCareTheme.primaryPink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapError(String message) => Center(
    child: Text(
      message,
      style: MatCareTheme.captionText.copyWith(
        color: MatCareTheme.mutedColor(context),
      ),
    ),
  );

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 28,
            color: MatCareTheme.mutedColor(context),
          ),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: MatCareTheme.bodyText.copyWith(
              color: MatCareTheme.mutedColor(context),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(_t('Try again', 'Jaribu tena')),
            style: FilledButton.styleFrom(
              backgroundColor: MatCareTheme.primaryPink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _facilityCard(CareFacility f) {
    final color = _facilityColor(f.type);
    final isSelected = _selected?.id == f.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: MatCareTheme.secondarySurfaceColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? color
              : MatCareTheme.borderColor(context).withValues(alpha: 0.75),
          width: isSelected ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() => _selected = f);
            _details(f);
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: color.withValues(alpha: 0.32),
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          _facilityIcon(f.type),
                          color: color,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  f.name,
                                  style: const TextStyle(
                                    color: MatCareTheme.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15.5,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (f.verified)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: MatCareTheme.success.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: MatCareTheme.success.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 11,
                                        color: MatCareTheme.success,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        _t('Verified', 'Imethibitishwa'),
                                        style: TextStyle(
                                          color: MatCareTheme.success,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _typeLabel(f.type),
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.navigation_rounded,
                                size: 11,
                                color: MatCareTheme.mutedColor(context)
                                    .withValues(alpha: 0.8),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                _distance(f),
                                style: TextStyle(
                                  color: MatCareTheme.mutedColor(context)
                                      .withValues(alpha: 0.85),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: MatCareTheme.mutedColor(context)
                          .withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        f.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MatCareTheme.mutedColor(context)
                              .withValues(alpha: 0.8),
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Source: ${f.source}${f.verified ? ' · MatCare verified' : ' · Not verified'}',
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context)
                        .withValues(alpha: 0.55),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: MatCareTheme.borderColor(context)
                      .withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (f.phone != null && f.phone!.trim().isNotEmpty)
                      IconButton(
                        tooltip: _t(
                          'Call ${f.name}',
                          'Piga simu kwa ${f.name}',
                        ),
                        onPressed: () => _callFacility(f),
                        icon: const Icon(Icons.call_outlined, size: 18),
                        visualDensity: VisualDensity.compact,
                      ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _selected = f);
                        _details(f);
                      },
                      icon: const Icon(Icons.info_outline_rounded, size: 14),
                      label: Text(
                        _t('Details', 'Maelezo'),
                        style: TextStyle(fontSize: 12),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: MatCareTheme.mutedColor(context),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => _makeRoute(f),
                      icon: const Icon(Icons.directions_outlined, size: 15),
                      label: Text(
                        _t('Route', 'Njia'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: MatCareTheme.primaryPink,
                        foregroundColor: MatCareTheme.white,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _distance(CareFacility f) {
    final origin = _resultsCenter ?? _center;
    final meters = Geolocator.distanceBetween(
      origin.latitude,
      origin.longitude,
      f.latitude,
      f.longitude,
    );
    return meters < 1000
        ? _t('${meters.round()} m away', '${meters.round()} m kutoka hapa')
        : _t(
            '${(meters / 1000).toStringAsFixed(1)} km away',
            '${(meters / 1000).toStringAsFixed(1)} km kutoka hapa',
          );
  }

  IconData _facilityIcon(CareFacilityType type) => switch (type) {
    CareFacilityType.hospital => Icons.local_hospital_rounded,
    CareFacilityType.maternityClinic => Icons.child_friendly_rounded,
    CareFacilityType.pharmacy => Icons.local_pharmacy_rounded,
    CareFacilityType.doctor => Icons.medical_services_rounded,
    CareFacilityType.clinic => Icons.healing_rounded,
    CareFacilityType.antenatalCare => Icons.favorite_rounded,
    _ => Icons.medical_services_rounded,
  };

  Color _facilityColor(CareFacilityType type) => switch (type) {
    CareFacilityType.hospital => MatCareTheme.primaryPink,
    CareFacilityType.maternityClinic => MatCareTheme.blushPink,
    CareFacilityType.pharmacy => MatCareTheme.success,
    CareFacilityType.doctor => MatCareTheme.warning,
    CareFacilityType.clinic => const Color(0xFF64B5F6),
    _ => MatCareTheme.primaryPink,
  };

  Future<void> _reportListing(CareFacility facility) async {
    if (facility.source != 'MatCare') {
      final uri = Uri.https('www.openstreetmap.org', '/note/new', {
        'lat': facility.latitude.toStringAsFixed(6),
        'lon': facility.longitude.toStringAsFixed(6),
        'text': 'Please check this facility listing: ${facility.name}',
      });
      try {
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          _message('Could not open OpenStreetMap to report this listing.');
        }
      } catch (_) {
        _message('Could not open OpenStreetMap to report this listing.');
      }
      return;
    }

    final detailsController = TextEditingController();
    String category = 'inaccurate_details';
    String? validationMessage;
    ({String category, String details})? report;
    try {
      report = await showDialog<({String category, String details})>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Report incorrect listing'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    facility.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Issue'),
                    items: const [
                      DropdownMenuItem(
                        value: 'inaccurate_details',
                        child: Text('Incorrect facility details'),
                      ),
                      DropdownMenuItem(
                        value: 'incorrect_phone',
                        child: Text('Incorrect phone number'),
                      ),
                      DropdownMenuItem(
                        value: 'incorrect_services',
                        child: Text('Incorrect listed services'),
                      ),
                      DropdownMenuItem(
                        value: 'moved_or_closed',
                        child: Text('Moved or closed'),
                      ),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: (value) {
                      if (value != null) setDialogState(() => category = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: detailsController,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      labelText: 'What should we correct?',
                      errorText: validationMessage,
                      alignLabelWithHint: true,
                    ),
                  ),
                  const Text(
                    'Do not include personal or health information. Reports are sent to MatCare for review.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final details = detailsController.text.trim();
                  if (details.length < 10) {
                    setDialogState(
                      () => validationMessage = 'Enter at least 10 characters.',
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, (
                    category: category,
                    details: details,
                  ));
                },
                child: const Text('Send report'),
              ),
            ],
          ),
        ),
      );
    } finally {
      detailsController.dispose();
    }
    if (report == null || !mounted) return;
    try {
      await _repository.reportMatCareFacility(
        facilityId: facility.id,
        category: report.category,
        details: report.details,
      );
      if (mounted) _message('Thank you. MatCare received your report.');
    } catch (error) {
      if (mounted) {
        _message(
          error is CareLocatorException
              ? error.message
              : 'The report could not be sent. Please try again.',
        );
      }
    }
  }

  void _details(CareFacility f) {
    final color = _facilityColor(f.type);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MatCareTheme.surfaceColor(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: MatCareTheme.borderColor(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: color.withValues(alpha: 0.35)),
                    ),
                    child: Center(
                      child: Icon(
                        _facilityIcon(f.type),
                        color: color,
                        size: 26,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.name,
                          style: MatCareTheme.headlineWhite(fontSize: 20)
                              .copyWith(color: MatCareTheme.textColor(context)),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _typeLabel(f.type),
                                style: TextStyle(
                                  color: color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _distance(f),
                              style: const TextStyle(
                                color: MatCareTheme.blushPink,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MatCareTheme.secondarySurfaceColor(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: MatCareTheme.borderColor(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 16,
                          color: MatCareTheme.primaryPink,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            f.address,
                            style: MatCareTheme.bodyText.copyWith(
                              color: MatCareTheme.mutedColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (f.phone != null) ...[
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () =>
                            launchUrl(Uri(scheme: 'tel', path: f.phone)),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 16,
                              color: MatCareTheme.success,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Phone: ${f.phone}',
                                style: const TextStyle(
                                  color: MatCareTheme.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      f.services.isEmpty
                          ? 'Services: not listed by the data source'
                          : 'Listed services: ${f.services.join(', ')}',
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      f.lastUpdated.millisecondsSinceEpoch == 0
                          ? 'Last checked: not provided by source'
                          : 'Directory timestamp: ${f.lastUpdated.toLocal().toString().substring(0, 16)} (not a clinical verification)',
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Source: ${f.source}${f.verified ? ' · Verified by MatCare' : ' · Not verified'}',
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                    if (f.type == CareFacilityType.hospital) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: MatCareTheme.warning.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: MatCareTheme.warning,
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Maternity services are not confirmed by this listing.',
                                style: TextStyle(
                                  color: MatCareTheme.warning,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_route != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: MatCareTheme.primaryPink.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.route_rounded,
                        size: 16,
                        color: MatCareTheme.primaryPink,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Route preview: ${(_route!.distanceMeters / 1000).toStringAsFixed(1)} km · about ${(_route!.durationSeconds / 60).round()} min (estimate)',
                          style: const TextStyle(
                            color: MatCareTheme.blushPink,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () => _reportListing(f),
                icon: const Icon(Icons.flag_outlined, size: 16),
                label: const Text('Report incorrect listing'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _routeLoading
                          ? null
                          : () {
                              Navigator.pop(context);
                              _makeRoute(f);
                            },
                      icon: _routeLoading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.route_rounded, size: 16),
                      label: const Text('Preview route'),
                      style: FilledButton.styleFrom(
                        backgroundColor: MatCareTheme.primaryPink,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _externalNavigation(f),
                      icon: const Icon(Icons.navigation_rounded, size: 16),
                      label: const Text('Navigate'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MatCareTheme.white,
                        side: BorderSide(
                          color: MatCareTheme.borderColor(context),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Close',
                    style: TextStyle(color: MatCareTheme.mutedColor(context)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }
}
