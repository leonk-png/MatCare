import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/care_facility.dart';
import '../services/care_facility_repository.dart';
import '../theme/app_theme.dart';

/// Maternal-care discovery backed by a replaceable, authorised directory.
class FindCareScreen extends StatefulWidget {
  const FindCareScreen({super.key, this.repository});
  final CareFacilityRepository? repository;

  @override
  State<FindCareScreen> createState() => _FindCareScreenState();
}

class _FindCareScreenState extends State<FindCareScreen> {
  final _search = TextEditingController();
  final _location = TextEditingController(text: 'Nairobi');
  late final CareFacilityRepository _repository;
  List<CareFacility> _facilities = [];
  CareFacilityType? _filter;
  CareFacility? _selected;
  bool _loading = true, _map = true;
  String? _error;
  final _saved = <String>{};

  @override
  void initState() { super.initState(); _repository = widget.repository ?? const DevelopmentCareFacilityRepository(); _load(); }
  @override
  void dispose() { _search.dispose(); _location.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await _repository.search(query: _search.text, location: _location.text.trim());
      if (mounted) setState(() { _facilities = values; _loading = false; });
    } catch (_) { if (mounted) setState(() { _error = 'We could not load care facilities. Please try again.'; _loading = false; }); }
  }

  List<CareFacility> get _results => _facilities.where((f) => _filter == null || f.type == _filter).toList();

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(backgroundColor: MatCareTheme.background, body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 10), child: _header()),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _searchInput()),
      Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 3), child: _locationInput()),
      _chips(),
      Padding(padding: const EdgeInsets.fromLTRB(20, 5, 20, 8), child: _disclosure()),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? _retry() : _body(results)),
    ])));
  }

  Widget _header() => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Icon(Icons.health_and_safety_outlined, color: MatCareTheme.blushPink, size: 30), const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Find Care', style: MatCareTheme.headlineWhite(fontSize: 28)), Text('Find the right care for you and your baby.', style: MatCareTheme.captionText)])),
    IconButton(tooltip: 'Emergency help', onPressed: _emergency, icon: const Icon(Icons.emergency_outlined, color: MatCareTheme.emergency)),
  ]);

  Widget _searchInput() => TextField(controller: _search, style: MatCareTheme.inputText, textInputAction: TextInputAction.search, onSubmitted: (_) => _load(), decoration: MatCareTheme.inputDecoration(hint: 'Hospital, clinic, service or neighbourhood', prefix: Icon(Icons.search, color: MatCareTheme.secondaryText), suffix: ValueListenableBuilder<TextEditingValue>(valueListenable: _search, builder: (_, value, _) => value.text.isEmpty ? const SizedBox.shrink() : IconButton(tooltip: 'Clear search', onPressed: () { _search.clear(); _load(); }, icon: const Icon(Icons.clear)))));
  Widget _locationInput() => Row(children: [Expanded(child: TextField(controller: _location, style: MatCareTheme.inputText, onSubmitted: (_) => _load(), decoration: MatCareTheme.inputDecoration(hint: 'Town or neighbourhood', prefix: const Icon(Icons.location_on_outlined, color: MatCareTheme.blushPink)))), const SizedBox(width: 8), IconButton.filledTonal(onPressed: _load, tooltip: 'Update location', icon: const Icon(Icons.refresh))]);
  Widget _chips() => SizedBox(height: 48, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20), children: [_chip('All facilities', null), ...CareFacilityType.values.map((type) => _chip(type.label, type))]));
  Widget _chip(String label, CareFacilityType? value) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(label), selected: _filter == value, onSelected: (_) => setState(() => _filter = value), selectedColor: MatCareTheme.primaryPink, labelStyle: TextStyle(color: _filter == value ? Colors.white : MatCareTheme.secondaryText)));
  Widget _disclosure() => Container(width: double.infinity, padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: MatCareTheme.warning.withValues(alpha: .13), borderRadius: BorderRadius.circular(10)), child: Text('Preview mode: local development fixtures only—not a live directory. Contacts, availability, services and distances are unavailable until a licensed directory is connected.', style: TextStyle(fontSize: 10.5, color: MatCareTheme.secondaryText)));

  Widget _body(List<CareFacility> results) => Column(children: [
    Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: SegmentedButton<bool>(segments: const [ButtonSegment(value: true, icon: Icon(Icons.map_outlined), label: Text('Map')), ButtonSegment(value: false, icon: Icon(Icons.format_list_bulleted), label: Text('List'))], selected: {_map}, onSelectionChanged: (value) => setState(() => _map = value.first))),
    if (_map) Padding(padding: const EdgeInsets.fromLTRB(20, 9, 20, 3), child: _mapPreview(results)),
    Expanded(child: results.isEmpty ? _empty() : ListView.builder(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), itemCount: results.length, itemBuilder: (_, index) => _card(results[index]))),
  ]);

  Widget _mapPreview(List<CareFacility> facilities) => Container(height: 145, width: double.infinity, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: const Color(0xFF274D4D), borderRadius: BorderRadius.circular(18), border: Border.all(color: MatCareTheme.border)), child: Stack(children: [
    const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF315C58), Color(0xFF203C44)])))),
    const Center(child: Icon(Icons.map_outlined, size: 94, color: Color(0x33FFFFFF))),
    ...List.generate(facilities.length, (i) { final active = _selected?.id == facilities[i].id; return Positioned(left: 48.0 + 90 * i, top: i.isEven ? 42 : 76, child: GestureDetector(onTap: () => setState(() => _selected = facilities[i]), child: Icon(Icons.location_on, size: active ? 35 : 29, color: active ? MatCareTheme.emergency : MatCareTheme.blushPink))); }),
    const Positioned(left: 12, bottom: 9, child: Text('Live map tiles and routing require a map provider.', style: TextStyle(color: Colors.white70, fontSize: 10))),
  ]));

  Widget _card(CareFacility facility) {
    final isSaved = _saved.contains(facility.id);
    final isSelected = _selected?.id == facility.id;

    return Card(
      color: MatCareTheme.cardSurface,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? MatCareTheme.primaryPink : MatCareTheme.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          unawaited(_capturePostHogEvent('care_facility_selected'));
          setState(() => _selected = facility);
          _details(facility);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_icon(facility.type), color: MatCareTheme.blushPink),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      facility.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: isSaved ? 'Unsave' : 'Save for this session',
                    onPressed: () => setState(() {
                      if (isSaved) {
                        _saved.remove(facility.id);
                      } else {
                        _saved.add(facility.id);
                      }
                    }),
                    icon: Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: MatCareTheme.blushPink,
                    ),
                  ),
                ],
              ),
              Text(
                facility.type.label,
                style: const TextStyle(
                  color: MatCareTheme.blushPink,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(facility.address, style: MatCareTheme.captionText),
              const SizedBox(height: 7),
              Row(
                children: [
                  TextButton(
                    onPressed: () => _details(facility),
                    child: const Text('View details'),
                  ),
                  Text(
                    'No verified call or directions',
                    style: TextStyle(
                      color: MatCareTheme.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  Future<void> _capturePostHogEvent(String event) async {
    try {
      await const MethodChannel(
        'com.example.flutter_application_1/posthog_identity',
      ).invokeMethod<void>('capture', {'event': event});
    } on MissingPluginException {
      // PostHog's native client is currently configured for Android only.
    } on PlatformException {
      // Analytics must not interrupt care discovery.
    }
  }

  IconData _icon(CareFacilityType type) => switch (type) { CareFacilityType.hospital => Icons.local_hospital_outlined, CareFacilityType.maternityClinic => Icons.child_friendly_outlined, CareFacilityType.antenatalCare => Icons.favorite_outline, CareFacilityType.specialist => Icons.medical_services_outlined, CareFacilityType.midwife => Icons.volunteer_activism_outlined };
  Widget _empty() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.search_off_outlined, size: 40, color: MatCareTheme.secondaryText), const SizedBox(height: 10), Text('No preview facilities match that search.', style: TextStyle(color: MatCareTheme.mainText)), TextButton(onPressed: () { _search.clear(); setState(() => _filter = null); _load(); }, child: const Text('Clear filters'))]));
  Widget _retry() => Center(child: FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Try again')));

  void _details(CareFacility f) => showModalBottomSheet(context: context, backgroundColor: MatCareTheme.cardSurface, builder: (_) => SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.name, style: MatCareTheme.headlineWhite(fontSize: 24)), const SizedBox(height: 5), Text(f.type.label, style: const TextStyle(color: MatCareTheme.blushPink)), const SizedBox(height: 14), Text(f.address, style: MatCareTheme.bodyText), const SizedBox(height: 14), const Text('Directory status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)), const SizedBox(height: 4), Text('No contact, hours, services, availability, booking or directions are verified for this preview record.', style: MatCareTheme.captionText), const SizedBox(height: 10), Text('Source: ${f.source}', style: MatCareTheme.captionText), const SizedBox(height: 14), OutlinedButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), label: const Text('Close'))]))));
  void _emergency() => Navigator.of(context).pushNamed('/sos');
}
