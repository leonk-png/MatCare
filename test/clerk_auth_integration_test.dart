import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_2/services/clerk_auth_bridge_mobile.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';
import 'package:flutter_application_2/widgets/auth_guard.dart';

class _MockHttpClient extends http.BaseClient {
  _MockHttpClient(this._handler);
  final Future<http.Response> Function(http.Request request) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final req = request as http.Request;
    final res = await _handler(req);
    return http.StreamedResponse(
      Stream.value(res.bodyBytes),
      res.statusCode,
      headers: res.headers,
    );
  }
}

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
      ClerkAuthService.overrideIsAvailable = false;
      addTearDown(() => ClerkAuthService.overrideIsAvailable = null);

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
      ClerkAuthService.overrideIsAvailable = false;
      addTearDown(() => ClerkAuthService.overrideIsAvailable = null);

      await tester.pumpWidget(
        const MaterialApp(
          home: GuestGuard(child: Scaffold(body: Text('GUEST SIGN IN'))),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('GUEST SIGN IN'), findsOneWidget);
    });
  });

  group('ClerkMobileAuthClient mobile authentication functions', () {
    const testKey = 'pk_test_ZXZvbHZlZC1tdWxlLTQ2Ni5jbGVyay5hY2NvdW50cy5kZXYk';

    tearDown(() {
      ClerkMobileAuthClient.setTestClient(null);
    });

    test('derives Frontend API URL from publishable key', () {
      final client = ClerkMobileAuthClient();
      expect(
        client.deriveFrontendApiUrl(testKey),
        equals('https://evolved-mule-466.clerk.accounts.dev/v1'),
      );
    });

    test('signUp handles pending email verification', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.contains('/client/sign_ups')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sua_test_123',
                'status': 'missing_requirements',
                'unverified_fields': ['email_address'],
              }
            }),
            200,
          );
        }
        return http.Response('{"response": {}}', 200);
      }));

      final result = await ClerkMobileAuthClient.instance.signUp(
        testKey,
        'test@example.com',
        'Password123!',
        'Mama Sarah',
      );
      final decoded = jsonDecode(result);
      expect(decoded['status'], equals('verification_pending'));
    });

    test('verifySignUp activates session and returns user', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.contains('/attempt_verification')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sua_test_123',
                'status': 'complete',
                'created_session_id': 'sess_test_123',
                'user': {
                  'id': 'user_test_123',
                  'first_name': 'Sarah',
                  'last_name': 'Otieno',
                  'email_addresses': [
                    {'id': 'idn_1', 'email_address': 'sarah@example.com'}
                  ],
                  'primary_email_address_id': 'idn_1',
                }
              }
            }),
            200,
          );
        }
        if (request.url.path.contains('/tokens')) {
          return http.Response(jsonEncode({'jwt': 'mock_jwt_token_123'}), 200);
        }
        return http.Response('{"response": {}}', 200);
      }));

      final result = await ClerkMobileAuthClient.instance.verifySignUp(testKey, '123456');
      final decoded = jsonDecode(result);
      expect(decoded['status'], equals('complete'));
      expect(decoded['user']['email'], equals('sarah@example.com'));
      expect(decoded['user']['firstName'], equals('Sarah'));
      expect(decoded['user']['name'], equals('Sarah Otieno'));
    });

    test('signIn with password completes session', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.endsWith('/client/sign_ins')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sia_test_123',
                'status': 'needs_first_factor',
              }
            }),
            200,
          );
        }
        if (request.url.path.contains('/attempt_first_factor')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sia_test_123',
                'status': 'complete',
                'created_session_id': 'sess_test_123',
                'user': {
                  'id': 'user_test_123',
                  'first_name': 'Sarah',
                  'last_name': 'Otieno',
                  'email_addresses': [
                    {'id': 'idn_1', 'email_address': 'sarah@example.com'}
                  ],
                  'primary_email_address_id': 'idn_1',
                }
              }
            }),
            200,
          );
        }
        if (request.url.path.contains('/tokens')) {
          return http.Response(jsonEncode({'jwt': 'mock_jwt_token_123'}), 200);
        }
        return http.Response('{"response": {}}', 200);
      }));

      final result = await ClerkMobileAuthClient.instance.signIn(
        testKey,
        'sarah@example.com',
        'Password123!',
      );
      final decoded = jsonDecode(result);
      expect(decoded['status'], equals('complete'));
      expect(decoded['user']['email'], equals('sarah@example.com'));
    });

    test('accessToken retrieves active JWT token', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.contains('/tokens')) {
          return http.Response(jsonEncode({'jwt': 'mock_jwt_token_123'}), 200);
        }
        return http.Response('{"response": {}}', 200);
      }));

      final tokenJson = await ClerkMobileAuthClient.instance.accessToken(testKey);
      final decoded = jsonDecode(tokenJson);
      expect(decoded['token'], equals('mock_jwt_token_123'));
    });

    test('signOut clears credentials and user', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        return http.Response('{"response": {}}', 200);
      }));

      await ClerkMobileAuthClient.instance.signOut(testKey);
      final userJson = await ClerkMobileAuthClient.instance.currentUser(testKey);
      final decoded = jsonDecode(userJson);
      expect(decoded['user'], isNull);

      final tokenJson = await ClerkMobileAuthClient.instance.accessToken(testKey);
      expect(jsonDecode(tokenJson)['token'], isNull);
    });
  });
}
