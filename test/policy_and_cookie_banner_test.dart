import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/services/tracking_consent_service.dart';
import 'package:flutter_application_2/widgets/cookie_consent_banner.dart';
import 'package:flutter_application_2/screens/policy_viewer_screen.dart';
import 'package:flutter_application_2/screens/settings_screen.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await TrackingConsentService.instance.reset();
  });

  group('TrackingConsentService', () {
    test('initial state hasAnswered is false', () async {
      final state = await TrackingConsentService.instance.load();
      expect(state.hasAnswered, isFalse);
      expect(state.strictlyNecessary, isTrue);
    });

    test('acceptAll sets all permissions to true and hasAnswered to true',
        () async {
      await TrackingConsentService.instance.acceptAll();
      final state = TrackingConsentService.instance.consentNotifier.value;
      expect(state.hasAnswered, isTrue);
      expect(state.strictlyNecessary, isTrue);
      expect(state.functional, isTrue);
      expect(state.analytics, isTrue);
    });

    test('rejectNonEssential sets functional and analytics to false', () async {
      await TrackingConsentService.instance.rejectNonEssential();
      final state = TrackingConsentService.instance.consentNotifier.value;
      expect(state.hasAnswered, isTrue);
      expect(state.strictlyNecessary, isTrue);
      expect(state.functional, isFalse);
      expect(state.analytics, isFalse);
    });

    test('updateConsent sets custom granular choices', () async {
      await TrackingConsentService.instance.updateConsent(
        functional: true,
        analytics: false,
      );
      final state = TrackingConsentService.instance.consentNotifier.value;
      expect(state.hasAnswered, isTrue);
      expect(state.functional, isTrue);
      expect(state.analytics, isFalse);
    });
  });

  group('CookieConsentBanner Widget', () {
    testWidgets('shows banner when unanswered and dismisses on Accept All', (
      tester,
    ) async {
      await TrackingConsentService.instance.reset();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: const [
                  SizedBox(height: 20),
                  CookieConsentBanner(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Privacy & Cookie Preferences'), findsOneWidget);
      expect(find.text('Accept All'), findsOneWidget);
      expect(find.text('Reject Non-Essential'), findsOneWidget);

      // Scroll the button into view first, then tap.
      final acceptButton = find.text('Accept All');
      await tester.scrollUntilVisible(
        acceptButton,
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.tap(acceptButton);
      await tester.pumpAndSettle();

      // Banner should disappear
      expect(find.text('Privacy & Cookie Preferences'), findsNothing);
      expect(
        TrackingConsentService.instance.consentNotifier.value.analytics,
        isTrue,
      );
    });

    testWidgets('dismisses banner on Reject Non-Essential', (tester) async {
      await TrackingConsentService.instance.reset();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: const [
                  SizedBox(height: 20),
                  CookieConsentBanner(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rejectButton = find.text('Reject Non-Essential');
      await tester.scrollUntilVisible(
        rejectButton,
        200,
        scrollable: find.byType(Scrollable),
      );
      await tester.tap(rejectButton);
      await tester.pumpAndSettle();

      expect(find.text('Privacy & Cookie Preferences'), findsNothing);
      expect(
        TrackingConsentService.instance.consentNotifier.value.analytics,
        isFalse,
      );
    });
  });

  group('PolicyViewerScreen', () {
    testWidgets('renders Privacy Policy tab with on-device callout', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: PolicyViewerScreen(initialTab: 0)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Legal & Policies'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('On-Device Privacy Architecture'), findsOneWidget);

      // Scroll to the medical disclaimer callout
      final disclaimerFinder = find.textContaining('Medical Disclaimer');
      await tester.scrollUntilVisible(
        disclaimerFinder,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(disclaimerFinder, findsOneWidget);
    });

    testWidgets('renders Terms of Use tab with emergency notice', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: PolicyViewerScreen(initialTab: 1)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Emergency Medical Notice'), findsOneWidget);
      expect(find.text('1. Agreement to Terms'), findsOneWidget);
    });

    testWidgets('renders Cookie Policy tab with cookie preferences button', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: PolicyViewerScreen(initialTab: 2)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Cookie & Tracking Notice'), findsOneWidget);
      expect(
        find.text('Manage Cookie & Tracking Preferences'),
        findsOneWidget,
      );
    });
  });

  group('SettingsScreen Legal & Policies Section', () {
    testWidgets('shows Legal & Policies items in settings screen', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.pumpAndSettle();

      final legalSection = find.text('LEGAL & POLICIES');
      await tester.scrollUntilVisible(
        legalSection,
        300,
        scrollable: find.byType(Scrollable),
      );
      expect(legalSection, findsOneWidget);

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);

      final cookieTile = find.text('Cookie & Tracking Policy');
      await tester.scrollUntilVisible(
        cookieTile,
        200,
        scrollable: find.byType(Scrollable),
      );
      expect(cookieTile, findsOneWidget);

      final cookiePrefsTile = find.text('Cookie & Tracking Preferences');
      await tester.scrollUntilVisible(
        cookiePrefsTile,
        200,
        scrollable: find.byType(Scrollable),
      );
      expect(cookiePrefsTile, findsOneWidget);
    });
  });
}
