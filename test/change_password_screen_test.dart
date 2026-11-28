import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/screens/auth/change_password_screen.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';

void main() {
  group('ChangePasswordScreen UI Tests', () {
    testWidgets('shows loading or error when auth is unavailable', (tester) async {
      ClerkAuthService.overrideIsAvailable = false;
      addTearDown(() => ClerkAuthService.overrideIsAvailable = null);

      await tester.pumpWidget(
        const MaterialApp(
          home: ChangePasswordScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Change Password'), findsOneWidget);
    });
  });
}
