/// A provider-neutral representation of a maternal-care facility.
///
/// Coordinates, contacts and operational details are optional by design: the UI
/// only renders them when the upstream source has supplied and verified them.
class CareFacility {
  const CareFacility({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.source,
    required this.lastUpdated,
    this.phone,
    this.services = const [],
    this.directionsUrl,
    this.bookingUrl,
    this.verified = false,
    this.distanceMeters,
  });

  final String id;
  final String name;
  final CareFacilityType type;
  final String address;
  final double latitude;
  final double longitude;
  final String source;
  final DateTime lastUpdated;
  final String? phone;
  final List<String> services;
  final Uri? directionsUrl;
  final Uri? bookingUrl;
  final bool verified;
  final double? distanceMeters;
}

enum CareFacilityType {
  hospital,
  clinic,
  maternityClinic,
  pharmacy,
  doctor,
  antenatalCare,
  specialist,
  midwife,
}

extension CareFacilityTypeLabel on CareFacilityType {
  String get label => switch (this) {
    CareFacilityType.hospital => 'Hospital',
    CareFacilityType.clinic => 'Clinic',
    CareFacilityType.maternityClinic => 'Maternity clinic',
    CareFacilityType.pharmacy => 'Pharmacy',
    CareFacilityType.doctor => 'Doctor',
    CareFacilityType.antenatalCare => 'Antenatal care',
    CareFacilityType.specialist => 'Doctor & specialist',
    CareFacilityType.midwife => 'Midwife',
  };
}
