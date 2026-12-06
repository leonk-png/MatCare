import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/models/partner_models.dart';
import 'package:flutter_application_2/screens/partner/partner_dashboard_tabs.dart';

void main() {
  test('PartnerDashboardData parses authorized data and omits unshared fields', () {
    final data = PartnerDashboardData.fromJson({
      'connected': true,
      'link': {
        'id': 'link-1',
        'inviteCode': 'AB12CD34',
        'relationshipLabel': 'Husband',
        'status': 'approved',
        'motherName': 'Amina',
        'partnerName': 'Juma',
        'permissions': {
          'sharePregnancyOverview': true,
          'shareBloodPressure': true,
          'shareWeight': false,
          'shareBloodSugar': false,
          'shareSymptoms': false,
          'shareMood': false,
          'shareHealthUpdates': true,
          'shareVisitSummaries': false,
          'shareAppointments': true,
          'shareBabyDevelopment': true,
        },
      },
      'pregnancyOverview': {
        'id': 'preg-1',
        'pregnancyWeek': 28,
        'estimatedDueDate': '2027-03-01',
        'pregnancyStatus': 'active',
      },
      'appointments': [
        {
          'id': 'appt-1',
          'title': 'Antenatal Clinic',
          'appointment_type': 'antenatal',
          'appointment_date': '2026-12-20',
          'location': 'MatCare Hospital',
          'status': 'scheduled',
        },
      ],
      'health': {
        'bloodPressure': [
          {
            'id': 'bp-1',
            'systolic': 118,
            'diastolic': 76,
            'recorded_at': '2026-12-05T10:00:00Z',
          },
        ],
      },
      'notifications': [],
      'unreadNotificationCount': 0,
    });

    expect(data.connected, isTrue);
    expect(data.pregnancyOverview?.resolvedWeek, 28);
    expect(data.pregnancyOverview?.trimester, 'Third Trimester');
    expect(data.health.bloodPressure?.length, 1);
    expect(data.health.weight, isNull);
    expect(data.health.bloodSugar, isNull);
  });

  testWidgets('PartnerHealthTab shows authorized BP and hides unshared weight',
      (tester) async {
    final data = PartnerDashboardData(
      connected: true,
      link: const PartnerLink(
        id: 'link-1',
        inviteCode: 'AB12CD34',
        relationshipLabel: 'Husband',
        status: 'approved',
        motherName: 'Amina',
        permissions: PartnerPermissions(
          shareBloodPressure: true,
          shareWeight: false,
        ),
      ),
      health: PartnerHealthSnapshot(
        bloodPressure: [
          PartnerBloodPressureReading(
            id: 'bp-1',
            systolic: 120,
            diastolic: 78,
            recordedAt: DateTime(2026, 12, 5, 10, 0),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PartnerHealthTab(dashboard: data),
        ),
      ),
    );

    expect(find.text('120/78 mmHg'), findsOneWidget);
    expect(
      find.text('Weight tracking is private. Amina has not shared this section.'),
      findsOneWidget,
    );
  });
}
