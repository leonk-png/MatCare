import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/screens/sos_emergency_screen.dart';
import 'package:flutter_application_2/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows dated emergency sources and direct call options', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(theme: MatCareTheme.theme, home: const SosEmergencyScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Call 999'), findsOneWidget);
    expect(find.text('Call 922'), findsOneWidget);
    expect(find.text('Call 112'), findsOneWidget);
    expect(find.text('Call 911'), findsOneWidget);
    expect(find.text('Police source'), findsOneWidget);
    expect(find.text('Ambulance source'), findsOneWidget);
    expect(
      find.text(
        'If you believe someone needs immediate help, call local emergency services or seek in-person care now.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('severe bleeding'), findsNothing);
    expect(
      find.textContaining(
        'Official source pages last reviewed: 13 November 2026',
      ),
      findsOneWidget,
    );

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });
}
