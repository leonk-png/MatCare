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

  testWidgets('shows weekly growth and care guidance with an estimated week', (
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('This week'), findsOneWidget);
    expect(find.text("YOUR BABY'S GROWTH"), findsOneWidget);
    expect(find.text('Care guidance'), findsOneWidget);
    expect(find.textContaining('being reviewed'), findsNothing);
    expect(find.text('Open Emergency SOS'), findsOneWidget);
  });
}
