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
    expect(find.text('Not provided'), findsNWidgets(2));
    expect(find.text('Not set'), findsOneWidget);
    expect(find.textContaining('MC-2026-8841'), findsNothing);
    expect(find.textContaining('Amara Osei-Bonsu'), findsNothing);
    expect(find.text('O+'), findsNothing);
    expect(find.textContaining('not a medical ID or QR code'), findsOneWidget);
  });
}
