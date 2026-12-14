import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/models/partner_models.dart';
import 'package:flutter_application_2/screens/partner/partner_journey_and_profile_tabs.dart';
import 'package:flutter_application_2/screens/partner/partner_sign_in_screen.dart';
import 'package:flutter_application_2/screens/partner/partner_sign_up_screen.dart';
import 'package:flutter_application_2/services/partner_service.dart';

class _FakePartnerService extends PartnerService {
  @override
  Future<PartnerProfile> fetchPartnerProfile() async {
    return const PartnerProfile(
      id: 'partner-1',
      email: 'juma@example.com',
      fullName: 'Juma',
      phoneNumber: '+254712345678',
      country: 'Kenya',
      relationship: 'Husband',
    );
  }
}

void main() {
  testWidgets('PartnerSignUpScreen renders all required fields and validates',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PartnerSignUpScreen(),
      ),
    );

    expect(find.text('Partner Sign Up'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('Relationship to Pregnant Woman'), findsOneWidget);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    // Submit empty form -> validation errors appear
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pump();

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('PartnerSignInScreen renders all required fields', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PartnerSignInScreen(),
      ),
    );

    expect(find.text('Partner Sign In'), findsOneWidget);
    expect(find.text('Email or Phone Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Remember me'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Partner Account'), findsOneWidget);
  });

  testWidgets(
      "PartnerJourneyTab renders all 7 sections and respects privacy permissions",
      (tester) async {
    final data = PartnerDashboardData(
      connected: true,
      link: const PartnerLink(
        id: 'link-1',
        inviteCode: 'AB12CD34',
        relationshipLabel: 'Husband',
        status: 'approved',
        motherName: 'Amina',
        permissions: PartnerPermissions(
          sharePregnancyOverview: true,
          shareEstimatedDueDate: true,
          shareMilestones: true,
          shareBabyDevelopment: true,
          shareAppointments: true,
          shareMedicalInfo: false,
          shareBloodPressure: false,
          shareWeight: false,
        ),
      ),
      pregnancyOverview: PartnerPregnancyOverview(
        id: 'preg-1',
        pregnancyWeek: 24,
        estimatedDueDate: DateTime(2027, 4, 1),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PartnerJourneyTab(dashboard: data),
        ),
      ),
    );

    expect(find.text("Partner's Pregnancy Journey"), findsOneWidget);
    expect(find.text('Read-only'), findsOneWidget);
    expect(find.text('1. Pregnancy Overview'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('4. Pregnancy Milestones'), 300);
    expect(find.text('4. Pregnancy Milestones'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('5. Shared Appointments'), 300);
    expect(find.text('5. Shared Appointments'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('6. Shared Health Updates'), 300);
    expect(find.text('6. Shared Health Updates'), findsOneWidget);
    expect(
      find.text(
        'Health & medical updates is private. Amina has not shared this section.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('7. Partner Support Tips'), 300);
    expect(find.text('7. Partner Support Tips'), findsOneWidget);
  });

  testWidgets('PartnerProfileTab renders profile, preferences, and disconnect',
      (tester) async {
    final data = PartnerDashboardData(
      connected: true,
      link: const PartnerLink(
        id: 'link-1',
        inviteCode: 'AB12CD34',
        relationshipLabel: 'Husband',
        status: 'approved',
        motherName: 'Amina',
        motherEmail: 'amina@example.com',
        permissions: PartnerPermissions(),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PartnerProfileTab(
            dashboard: data,
            partnerName: 'Juma',
            partnerEmail: 'juma@example.com',
            service: _FakePartnerService(),
            onRefresh: () async {},
          ),
        ),
      ),
    );

    expect(find.text('Juma'), findsOneWidget);
    expect(find.text('Connected Pregnant Woman'), findsOneWidget);
    expect(find.text('Disconnect Account'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Notification Preferences'), 300);
    expect(find.text('Notification Preferences'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Privacy Settings'), 300);
    expect(find.text('Privacy Settings'), findsOneWidget);
  });
}
