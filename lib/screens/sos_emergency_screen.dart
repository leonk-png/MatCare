import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/maternal_profile.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';

/// A fast, local-first emergency handoff. This screen only opens the device
/// phone/SMS applications; it never represents a call, dispatch, message, or
/// location share as completed when MatCare cannot verify it.
class SosEmergencyScreen extends StatefulWidget {
  const SosEmergencyScreen({super.key});

  @override
  State<SosEmergencyScreen> createState() => _SosEmergencyScreenState();
}

class _SosEmergencyScreenState extends State<SosEmergencyScreen> {
  final _contactsKey = GlobalKey();
  MaternalProfile? _profile;
  bool _loading = true;
  String? _actionStatus;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await OnboardingStorage.loadProfileDraft();
      if (mounted) {
        setState(() {
          _profile = profile;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        _setStatus(
          'Your trusted contact could not be loaded. You can still call emergency services.',
        );
      }
    }
  }

  void _setStatus(String text) {
    if (mounted) setState(() => _actionStatus = text);
  }

  Future<void> _call(String number, String label) async {
    unawaited(_capturePostHogEvent('emergency_call_requested'));
    _setStatus('Opening your phone app for $label…');
    try {
      final opened = await launchUrl(
        Uri(scheme: 'tel', path: number),
        mode: LaunchMode.externalApplication,
      );
      _setStatus(
        opened
            ? 'Phone app opened for $label. Place the call to continue.'
            : 'We could not open the phone app. Dial $number manually.',
      );
    } catch (_) {
      _setStatus('We could not open the phone app. Dial $number manually.');
    }
  }

  Future<void> _textTrustedContact(String number) async {
    const message = 'I need urgent help. Please call me or arrange assistance.';
    unawaited(_capturePostHogEvent('emergency_message_requested'));
    _setStatus('Opening your messaging app…');
    try {
      final opened = await launchUrl(
        Uri(
          scheme: 'sms',
          path: number,
          queryParameters: const {'body': message},
        ),
        mode: LaunchMode.externalApplication,
      );
      _setStatus(
        opened
            ? 'Messaging app opened with an emergency draft. Review it and tap send.'
            : 'We could not open messaging. Call your trusted contact instead.',
      );
    } catch (_) {
      _setStatus(
        'We could not open messaging. Call your trusted contact instead.',
      );
    }
  }

  Future<void> _capturePostHogEvent(String event) async {
    try {
      await const MethodChannel(
        'com.example.flutter_application_1/posthog_identity',
      ).invokeMethod<void>('capture', {'event': event});
    } on MissingPluginException {
      // PostHog's native client is currently configured for Android only.
    } on PlatformException {
      // Analytics must not interrupt an emergency handoff.
    }
  }

  void _showLocationInfo() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Location sharing unavailable'),
      content: const Text(
        'This version of MatCare does not request location permission or collect your location. No location has been shared. You can tell emergency services or your trusted contact where you are when you call or message them.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final contactName = profile?.emergencyContactName?.trim();
    final contactPhone = profile?.emergencyContactPhone?.trim();
    final hasTrustedContact =
        contactName?.isNotEmpty == true && contactPhone?.isNotEmpty == true;

    return Scaffold(
      backgroundColor: MatCareTheme.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Emergency SOS',
                            style: MatCareTheme.headlineWhite(fontSize: 30),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Need urgent help? Choose an emergency action below.',
                        style: MatCareTheme.bodyText,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _locationBanner(),
                    const SizedBox(height: 20),
                    Semantics(
                      button: true,
                      label:
                          'Get emergency help. Shows emergency call options.',
                      child: SizedBox(
                        height: 64,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MatCareTheme.emergency,
                          ),
                          onPressed: () => Scrollable.ensureVisible(
                            _contactsKey.currentContext!,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                          ),
                          icon: const Icon(Icons.emergency_rounded, size: 27),
                          label: const Text('GET EMERGENCY HELP'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _urgentGuidance(),
                    if (_actionStatus != null) ...[
                      const SizedBox(height: 14),
                      Semantics(
                        liveRegion: true,
                        child: _statusBanner(_actionStatus!),
                      ),
                    ],
                    const SizedBox(height: 26),
                    Text(
                      'EMERGENCY CONTACTS',
                      key: _contactsKey,
                      style: MatCareTheme.fieldLabel,
                    ),
                    const SizedBox(height: 9),
                    _card([
                      _contactTile(
                        Icons.local_hospital_outlined,
                        'National emergency response',
                        '999 or 112 · Police, fire and ambulance response',
                        'Call 999',
                        () => _call('999', 'national emergency response'),
                        emergency: true,
                      ),
                      _contactTile(
                        Icons.emergency_outlined,
                        'National ambulance dispatch',
                        '922 · National emergency medical dispatch',
                        'Call 922',
                        () => _call('922', 'national ambulance dispatch'),
                        emergency: true,
                      ),
                    ]),
                    const SizedBox(height: 22),
                    Text('TRUSTED CONTACT', style: MatCareTheme.fieldLabel),
                    const SizedBox(height: 9),
                    _card(
                      hasTrustedContact
                          ? [
                              _contactTile(
                                Icons.person_outline_rounded,
                                contactName!,
                                profile?.emergencyContactRelationship
                                            ?.trim()
                                            .isNotEmpty ==
                                        true
                                    ? 'Trusted contact · ${profile!.emergencyContactRelationship!.trim()}'
                                    : 'Trusted emergency contact',
                                'Call',
                                () => _call(contactPhone!, contactName),
                              ),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 2,
                                ),
                                leading: const Icon(
                                  Icons.sms_outlined,
                                  color: MatCareTheme.primaryPink,
                                ),
                                title: Text(
                                  'Send emergency message',
                                  style: MatCareTheme.tileLabel,
                                ),
                                subtitle: Text(
                                  'Opens your messaging app. No location is included.',
                                  style: MatCareTheme.captionText,
                                ),
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: MatCareTheme.secondaryText,
                                ),
                                onTap: () => _textTrustedContact(contactPhone!),
                              ),
                            ]
                          : [
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 8,
                                ),
                                leading: const Icon(
                                  Icons.person_add_alt_1_outlined,
                                  color: MatCareTheme.primaryPink,
                                ),
                                title: Text(
                                  'No trusted contact configured',
                                  style: MatCareTheme.tileLabel,
                                ),
                                subtitle: Text(
                                  'Add someone you trust in your profile so they are available here.',
                                  style: MatCareTheme.captionText,
                                ),
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: MatCareTheme.secondaryText,
                                ),
                                onTap: () =>
                                    Navigator.of(context).pushNamed('/profile'),
                              ),
                            ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'LOCATION & CARE PROVIDER',
                      style: MatCareTheme.fieldLabel,
                    ),
                    const SizedBox(height: 9),
                    _card([
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 2,
                        ),
                        leading: const Icon(
                          Icons.location_off_outlined,
                          color: MatCareTheme.warning,
                        ),
                        title: Text(
                          'Location sharing unavailable',
                          style: MatCareTheme.tileLabel,
                        ),
                        subtitle: Text(
                          'Location services are not connected in this build.',
                          style: MatCareTheme.captionText,
                        ),
                        trailing: Icon(
                          Icons.info_outline_rounded,
                          color: MatCareTheme.secondaryText,
                        ),
                        onTap: _showLocationInfo,
                      ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 2,
                        ),
                        leading: Icon(
                          Icons.medical_services_outlined,
                          color: MatCareTheme.secondaryText,
                        ),
                        title: Text(
                          'Maternity care provider not configured',
                          style: MatCareTheme.tileLabel,
                        ),
                        subtitle: Text(
                          'MatCare has no verified provider contact to show.',
                          style: MatCareTheme.captionText,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    Text(
                      'Emergency calls may require mobile network service. Opening the phone or messaging app does not confirm a call or message was completed.',
                      style: MatCareTheme.captionText,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _locationBanner() => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: _showLocationInfo,
    child: Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: MatCareTheme.warning.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MatCareTheme.warning.withValues(alpha: .55)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_off_outlined, color: MatCareTheme.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Location sharing is unavailable',
              style: MatCareTheme.captionText,
            ),
          ),
          Icon(
            Icons.info_outline_rounded,
            color: MatCareTheme.secondaryText,
            size: 18,
          ),
        ],
      ),
    ),
  );

  Widget _urgentGuidance() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: MatCareTheme.emergency.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: MatCareTheme.emergency.withValues(alpha: .5)),
    ),
    child: Text(
      'For severe bleeding, seizures, trouble breathing, chest pain, or another urgent maternal concern, call emergency services or seek immediate in-person care.',
      style: MatCareTheme.bodyText,
    ),
  );

  Widget _statusBanner(String status) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: MatCareTheme.inputSurface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: MatCareTheme.primaryPink.withValues(alpha: .65),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, color: MatCareTheme.blushPink),
        const SizedBox(width: 10),
        Expanded(child: Text(status, style: MatCareTheme.captionText)),
      ],
    ),
  );

  Widget _card(List<Widget> children) => Material(
    color: MatCareTheme.inputSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: MatCareTheme.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );

  Widget _contactTile(
    IconData icon,
    String title,
    String subtitle,
    String action,
    VoidCallback onTap, {
    bool emergency = false,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
    leading: Icon(
      icon,
      color: emergency ? MatCareTheme.emergency : MatCareTheme.primaryPink,
    ),
    title: Text(title, style: MatCareTheme.tileLabel),
    subtitle: Text(subtitle, style: MatCareTheme.captionText),
    trailing: TextButton(onPressed: onTap, child: Text(action)),
    onTap: onTap,
  );
}
