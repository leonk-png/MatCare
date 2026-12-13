import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
    expect(find.textContaining('not your medical details'), findsOneWidget);
    expect(find.text('Create secure QR code'), findsOneWidget);
    expect(find.textContaining('MC-2026-8841'), findsNothing);
    expect(find.textContaining('Amara Osei-Bonsu'), findsNothing);
    expect(find.text('O+'), findsNothing);
  });

  test('health summary QR payload never embeds saved profile details', () {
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

    expect(payload, contains('secure health summary'));
    expect(payload, isNot(contains('Jane Doe')));
    expect(payload, isNot(contains('A+')));
    expect(payload, isNot(contains('Penicillin')));
    expect(payload, isNot(contains('+254700000000')));
  });
}
