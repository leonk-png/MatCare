import '../models/care_facility.dart';

/// Boundary for an authorised facility directory. Replace this implementation
/// with the MatCare backend (or another licensed directory) in production.
abstract class CareFacilityRepository {
  Future<List<CareFacility>> search({String query = '', String? location});
}

/// Local preview data only. It deliberately carries no availability, ratings,
/// phone numbers, opening hours, services or distances.
class DevelopmentCareFacilityRepository implements CareFacilityRepository {
  const DevelopmentCareFacilityRepository();

  static final _facilities = <CareFacility>[
    CareFacility(
      id: 'preview-1',
      name: 'Central maternity hospital',
      type: CareFacilityType.hospital,
      address: 'Nairobi — address pending directory verification',
      latitude: -1.2864,
      longitude: 36.8172,
      source: 'Local development fixture',
      lastUpdated: DateTime(2026, 10, 13),
    ),
    CareFacility(
      id: 'preview-2',
      name: 'Community maternal clinic',
      type: CareFacilityType.maternityClinic,
      address: 'Nairobi — address pending directory verification',
      latitude: -1.3010,
      longitude: 36.8260,
      source: 'Local development fixture',
      lastUpdated: DateTime(2026, 10, 13),
    ),
    CareFacility(
      id: 'preview-3',
      name: 'Antenatal care centre',
      type: CareFacilityType.antenatalCare,
      address: 'Nairobi — address pending directory verification',
      latitude: -1.2755,
      longitude: 36.8040,
      source: 'Local development fixture',
      lastUpdated: DateTime(2026, 10, 13),
    ),
  ];

  @override
  Future<List<CareFacility>> search({
    String query = '',
    String? location,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return _facilities;
    return _facilities
        .where(
          (facility) =>
              '${facility.name} ${facility.type.label} ${facility.address}'
                  .toLowerCase()
                  .contains(term),
        )
        .toList();
  }
}
