import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/screens/journey_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('does not show a fabricated pregnancy week without a due date', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TrackerScreen())),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Add your due date to see your pregnancy timeline'),
      findsOneWidget,
    );
    expect(find.text('Week 24 · Second trimester'), findsNothing);
    expect(find.text('Set due date'), findsOneWidget);
  });

  testWidgets('keeps unreviewed weekly guidance out of the active timeline', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TrackerScreen(
            dueDate: DateTime.now().add(const Duration(days: 90)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pregnancy learning is being reviewed'), findsOneWidget);
    expect(find.text('Baby\'s Growth'), findsNothing);
    expect(find.textContaining('Illustrative only'), findsNothing);
    expect(find.textContaining('heavy bleeding'), findsNothing);
    expect(find.text('Open Emergency SOS'), findsOneWidget);
  });
}
