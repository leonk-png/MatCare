import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/widgets/home_action_sheets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<void> openSheet(
    WidgetTester tester,
    VoidCallback onPressed,
    String buttonText,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) =>
                TextButton(onPressed: onPressed, child: Text(buttonText)),
          ),
        ),
      ),
    );
    await tester.tap(find.text(buttonText));
    await tester.pumpAndSettle();
  }

  testWidgets('notification sheet does not show invented events', (
    tester,
  ) async {
    await openSheet(
      tester,
      () => HomeActionSheets.showNotificationsSheet(
        tester.element(find.text('Open')),
      ),
      'Open',
    );

    expect(find.text('No in-app notification history yet.'), findsOneWidget);
    expect(find.textContaining('Dr. Wangari'), findsNothing);
    expect(find.text('2 new'), findsNothing);
  });

  testWidgets('birth checklist avoids unsupported timing recommendations', (
    tester,
  ) async {
    await openSheet(
      tester,
      () => unawaited(
        HomeActionSheets.showBirthChecklistModal(
          tester.element(find.text('Open')),
        ),
      ),
      'Open',
    );

    expect(
      find.text('Optional items you may want to prepare for a hospital visit.'),
      findsOneWidget,
    );
    expect(find.textContaining('Week 34'), findsNothing);
  });

  testWidgets(
    'blood pressure form starts blank and cannot save sample values',
    (tester) async {
      var saved = false;
      await openSheet(
        tester,
        () => HomeActionSheets.showBloodPressureLogger(
          context: tester.element(find.text('Open')),
          onSaved: (_) => saved = true,
        ),
        'Open',
      );

      expect(
        tester
            .widgetList<TextFormField>(find.byType(TextFormField))
            .every((field) => field.controller?.text.isEmpty == true),
        isTrue,
      );
      await tester.tap(find.text('Save Reading'));
      await tester.pump();
      expect(saved, isFalse);
    },
  );

  testWidgets('weight form starts blank and cannot save a sample value', (
    tester,
  ) async {
    var saved = false;
    await openSheet(
      tester,
      () => HomeActionSheets.showWeightLogger(
        context: tester.element(find.text('Open')),
        onSaved: (_) => saved = true,
      ),
      'Open',
    );

    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text,
      isEmpty,
    );
    await tester.tap(find.text('Save Weight'));
    await tester.pump();
    expect(saved, isFalse);
  });

  testWidgets('appointment form requires a title and chosen date', (
    tester,
  ) async {
    var saved = false;
    await openSheet(
      tester,
      () => HomeActionSheets.showAppointmentScheduler(
        context: tester.element(find.text('Open')),
        onSaved: (_) => saved = true,
      ),
      'Open',
    );

    expect(
      tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .every((field) => field.controller?.text.isEmpty == true),
      isTrue,
    );
    expect(find.text('Choose a date'), findsOneWidget);
    await tester.tap(find.text('Save Appointment'));
    await tester.pump();
    expect(saved, isFalse);
  });
}
