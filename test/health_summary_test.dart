import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_application_2/models/maternal_profile.dart';
import 'package:flutter_application_2/widgets/home_action_sheets.dart';

void main() {
  testWidgets('health summary never invents a medical ID or health values', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => HomeActionSheets.showHealthIdModal(
                context: context,
                profile: const MaternalProfile(),
              ),
              child: const Text('Open summary'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open summary'));
    await tester.pumpAndSettle();

    expect(find.text('My health summary'), findsOneWidget);
    expect(find.text('Name not added'), findsOneWidget);
    expect(find.text('Not provided'), findsNWidgets(2));
    expect(find.text('Not set'), findsOneWidget);
    expect(find.textContaining('MC-2026-8841'), findsNothing);
    expect(find.textContaining('Amara Osei-Bonsu'), findsNothing);
    expect(find.text('O+'), findsNothing);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('not an official medical ID'), findsOneWidget);
  });

  test('health summary QR payload includes saved profile details', () {
    final payload = HomeActionSheets.buildHealthSummaryQrPayload(
      MaternalProfile(
        userName: 'Jane Doe',
        bloodType: BloodType.aPositive,
        pregnancyWeekNumber: 28,
        dueDate: DateTime(2027, 2, 14),
        allergiesText: 'Penicillin',
        conditions: const {PreExistingCondition.gestationalDiabetes},
        emergencyContactName: 'John Doe',
        emergencyContactRelationship: 'Spouse',
        emergencyContactPhone: '+254700000000',
      ),
    );

    expect(payload, contains('MatCare Health Summary'));
    expect(payload, contains('Name: Jane Doe'));
    expect(payload, contains('Blood type: A+'));
    expect(payload, contains('Pregnancy week: Week 28'));
    expect(payload, contains('Due date: 2027-02-14'));
    expect(payload, contains('Allergies: Penicillin'));
    expect(payload, contains('Conditions: Gestational diabetes'));
    expect(
      payload,
      contains('Emergency contact: John Doe (Spouse) +254700000000'),
    );
  });
}
