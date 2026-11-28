import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/services/auth_notifier.dart';
import 'package:flutter_application_2/services/clerk_auth_bridge_mobile.dart';
import 'package:http/http.dart' as http;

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
  TestWidgetsFlutterBinding.ensureInitialized();
  const testKey = 'pk_test_ZXZvbHZlZC1tdWxlLTQ2Ni5jbGVyay5hY2NvdW50cy5kZXYk';

  group('AuthNotifier State Management', () {
    tearDown(() {
      ClerkMobileAuthClient.setTestClient(null);
    });

    test('initializes with no user when storage is empty', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        return http.Response(jsonEncode({'response': {}}), 200);
      }));

      final notifier = AuthNotifier();
      expect(notifier.initializing, isTrue);
      expect(notifier.isSignedIn, isFalse);
      expect(notifier.user, isNull);

      await notifier.initialize();

      expect(notifier.initializing, isFalse);
      expect(notifier.isSignedIn, isFalse);
      expect(notifier.user, isNull);
      expect(notifier.busy, isFalse);
    });

    test('signUp returns false when email verification is pending', () async {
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

      final notifier = AuthNotifier();
      await notifier.initialize();

      int notifications = 0;
      notifier.addListener(() => notifications++);

      final isImmediate = await notifier.signUp(
        email: 'test@example.com',
        password: 'Password123!',
        name: 'Mama Sarah',
      );

      expect(isImmediate, isFalse);
      expect(notifier.busy, isFalse);
      expect(notifier.isSignedIn, isFalse);
      expect(notifications, greaterThan(0));
    });

    test('verifySignUp completes session and sets user', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.contains('/attempt_verification')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sua_test_123',
                'status': 'complete',
                'created_session_id': 'sess_123',
                'user': {
                  'id': 'user_123',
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
          return http.Response(jsonEncode({'jwt': 'token_123'}), 200);
        }
        return http.Response('{"response": {}}', 200);
      }));

      final notifier = AuthNotifier();
      await notifier.initialize();

      await notifier.verifySignUp('123456');

      expect(notifier.isSignedIn, isTrue);
      expect(notifier.user?.email, equals('sarah@example.com'));
      expect(notifier.user?.name, equals('Sarah Otieno'));
      expect(notifier.busy, isFalse);
    });

    test('signIn sets user on success', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.endsWith('/client/sign_ins')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sia_123',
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
                'id': 'sia_123',
                'status': 'complete',
                'created_session_id': 'sess_123',
                'user': {
                  'id': 'user_123',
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
          return http.Response(jsonEncode({'jwt': 'token_123'}), 200);
        }
        return http.Response('{"response": {}}', 200);
      }));

      final notifier = AuthNotifier();
      await notifier.initialize();

      final success = await notifier.signIn(
        email: 'sarah@example.com',
        password: 'Password123!',
      );

      expect(success, isTrue);
      expect(notifier.isSignedIn, isTrue);
      expect(notifier.user?.id, equals('user_123'));
    });

    test('signOut clears user and state', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        return http.Response('{"response": {}}', 200);
      }));

      final notifier = AuthNotifier();
      await notifier.signOut();

      expect(notifier.isSignedIn, isFalse);
      expect(notifier.user, isNull);
      expect(notifier.busy, isFalse);
    });

    test('clearError resets error property and notifies listeners', () async {
      final notifier = AuthNotifier();
      bool notified = false;
      notifier.addListener(() => notified = true);

      notifier.clearError();
      expect(notifier.error, isNull);

      // Force an error state via invalid signIn
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        return http.Response(
          jsonEncode({
            'errors': [
              {'message': 'Invalid credentials'}
            ]
          }),
          400,
        );
      }));

      try {
        await notifier.signIn(email: 'err@example.com', password: 'bad');
      } catch (_) {}

      expect(notifier.error, isNotNull);
      notified = false;
      notifier.clearError();
      expect(notifier.error, isNull);
      expect(notified, isTrue);
    });
  });

  group('ClerkMobileAuthClient Password Reset & Error Handling', () {
    tearDown(() {
      ClerkMobileAuthClient.setTestClient(null);
    });

    test('requestPasswordReset prepares reset_password_email_code factor', () async {
      bool prepareCalled = false;
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.endsWith('/client/sign_ins')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sia_reset_123',
                'status': 'needs_first_factor',
                'supported_first_factors': [
                  {
                    'strategy': 'reset_password_email_code',
                    'email_address_id': 'idn_reset_1',
                  }
                ],
              }
            }),
            200,
          );
        }
        if (request.url.path.contains('/prepare_first_factor')) {
          prepareCalled = true;
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sia_reset_123',
                'status': 'needs_first_factor',
              }
            }),
            200,
          );
        }
        return http.Response('{"response": {}}', 200);
      }));

      final res = await ClerkMobileAuthClient.instance.requestPasswordReset(
        testKey,
        'reset@example.com',
      );
      final decoded = jsonDecode(res);
      expect(decoded['status'], equals('reset_pending'));
      expect(prepareCalled, isTrue);
    });

    test('completePasswordReset finishes reset and activates session', () async {
      ClerkMobileAuthClient.setTestClient(_MockHttpClient((request) async {
        if (request.url.path.contains('/attempt_first_factor')) {
          return http.Response(
            jsonEncode({
              'response': {
                'id': 'sia_reset_123',
                'status': 'complete',
                'created_session_id': 'sess_reset_123',
                'user': {
                  'id': 'user_reset_123',
                  'first_name': 'Amina',
                  'email_addresses': [
                    {'id': 'idn_1', 'email_address': 'amina@example.com'}
                  ],
                }
              }
            }),
            200,
          );
        }
        if (request.url.path.contains('/tokens')) {
          return http.Response(jsonEncode({'jwt': 'new_jwt_123'}), 200);
        }
        return http.Response('{"response": {}}', 200);
      }));

      final res = await ClerkMobileAuthClient.instance.completePasswordReset(
        testKey,
        '654321',
        'NewStrongPass8!',
      );
      final decoded = jsonDecode(res);
      expect(decoded['status'], equals('complete'));
      expect(decoded['user']['email'], equals('amina@example.com'));
    });

    test('concurrent storage access does not throw or race', () async {
      final futures = List.generate(
        10,
        (_) => ClerkMobileAuthClient.instance.currentUser(testKey),
      );
      final results = await Future.wait(futures);
      expect(results.length, equals(10));
    });
  });
}
