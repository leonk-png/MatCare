import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/screens/settings_screen.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';

void main() {
  testWidgets('data storage explanation names locator and AI providers', (
    tester,
  ) async {
    ClerkAuthService.overrideIsAvailable = false;
    addTearDown(() => ClerkAuthService.overrideIsAvailable = null);

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Account notifications are not available'),
      findsOneWidget,
    );
    expect(find.text('Push notifications'), findsNothing);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    final storageTile = find.text('Where your data is stored');
    await tester.scrollUntilVisible(
      storageTile,
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(storageTile);
    await tester.pumpAndSettle();

    expect(find.textContaining('OpenFreeMap'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
    expect(find.textContaining('OSRM'), findsOneWidget);
    expect(find.textContaining('stored for review'), findsOneWidget);
    expect(
      find.textContaining('personal or health information'),
      findsOneWidget,
    );
    expect(find.textContaining('Google Gemini'), findsOneWidget);
  });

  testWidgets('delete on-device MatCare data clears local records', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'matcare_language_code': 'sw',
      'unrelated_preference': 'keep',
    });
    FlutterSecureStorage.setMockInitialValues({
      'matcare_local_v1_matcare_profile_draft': '{"name":"Ada"}',
    });

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/onboarding': (_) =>
              const Scaffold(body: Text('Onboarding started')),
        },
        home: const SettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final deleteTile = find.text('Delete on-device MatCare data');
    await tester.scrollUntilVisible(
      deleteTile,
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    await tester.tap(deleteTile);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Uploaded cloud documents are separate'),
      findsOneWidget,
    );

    await tester.tap(find.text('Delete local data'));
    await tester.pumpAndSettle();

    expect(find.text('Onboarding started'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('matcare_language_code'), isNull);
    expect(preferences.getString('unrelated_preference'), 'keep');
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
  });
}
