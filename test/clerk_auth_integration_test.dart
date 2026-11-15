import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';
import 'package:flutter_application_2/widgets/auth_guard.dart';

void main() {
  group('ClerkAuthUser model', () {
    test('serializes and deserializes user correctly', () {
      final user = ClerkAuthUser.fromJson({
        'id': 'user_123',
        'email': 'jane.doe@example.com',
        'name': 'Jane Doe',
        'firstName': 'Jane',
        'lastName': 'Doe',
        'imageUrl': 'https://img.clerk.com/avatar.png',
      });

      expect(user.id, equals('user_123'));
      expect(user.email, equals('jane.doe@example.com'));
      expect(user.name, equals('Jane Doe'));
      expect(user.firstName, equals('Jane'));
      expect(user.lastName, equals('Doe'));
      expect(user.imageUrl, equals('https://img.clerk.com/avatar.png'));

      final json = user.toJson();
      expect(json['id'], equals('user_123'));
      expect(json['email'], equals('jane.doe@example.com'));
      expect(json['name'], equals('Jane Doe'));
      expect(json['imageUrl'], equals('https://img.clerk.com/avatar.png'));
    });
  });

  group('Auth Guards', () {
    testWidgets('AuthGuard renders child when Clerk is not available', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AuthGuard(
            routeName: '/protected',
            child: Scaffold(body: Text('PROTECTED CONTENT')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PROTECTED CONTENT'), findsOneWidget);
    });

    testWidgets('GuestGuard renders child when unauthenticated', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: GuestGuard(
            child: Scaffold(body: Text('GUEST SIGN IN')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('GUEST SIGN IN'), findsOneWidget);
    });
  });
}
