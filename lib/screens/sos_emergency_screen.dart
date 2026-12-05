import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/maternal_profile.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';

/// A fast, local-first emergency handoff. This screen only opens the device
/// phone/SMS applications; it never represents a call, dispatch, message, or
/// location share as completed when MatCare cannot verify it.
class SosEmergencyScreen extends StatefulWidget {
  const SosEmergencyScreen({super.key});

  @override
  State<SosEmergencyScreen> createState() => _SosEmergencyScreenState();
}

class _SosEmergencyScreenState extends State<SosEmergencyScreen> {
  static const _policeSourceUrl =
      'https://www.nationalpolice.go.ke/sites/default/files/2026-11/NPS%20Handbook_2026_Email_Complete.pdf';
  static const _ambulanceSourceUrl =
      'https://health.go.ke/index.php/president-ruto-launches-national-ambulance-dispatch-centre-strengthen-emergency-care-nationwide';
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

  Future<void> _openSource(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      _setStatus('Could not open the emergency number source.');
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
      backgroundColor: MatCareTheme.pageColor(context),
      body: Container(
        decoration: BoxDecoration(
          color: MatCareTheme.isLight(context)
              ? MatCareTheme.pageColor(context)
              : null,
          gradient: MatCareTheme.isLight(context)
              ? null
              : MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ResponsiveContent(
                  maxWidth: 760,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      Responsive.pagePadding(context),
                      12,
                      Responsive.pagePadding(context),
                      32,
                    ),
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
                            style: MatCareTheme.headlineWhite(
                              fontSize: 30,
                            ).copyWith(color: MatCareTheme.textColor(context)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Need urgent help? Choose an emergency action below.',
                        style: MatCareTheme.bodyText.copyWith(
                          color: MatCareTheme.mutedColor(context),
                        ),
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
                            backgroundColor: MatCareTheme.emergencyButton,
                            foregroundColor: MatCareTheme.white,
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
                      style: MatCareTheme.fieldLabel.copyWith(
                        color: MatCareTheme.accentTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _card([
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Numbers shown for Kenya. MatCare does not detect your country; outside Kenya, call your local emergency service. MatCare has no live verification feed.',
                            style: MatCareTheme.captionText.copyWith(
                              color: MatCareTheme.mutedColor(context),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Official source pages last reviewed: 2 December 2026. MatCare does not monitor changes; confirm availability locally.',
                            style: MatCareTheme.captionText.copyWith(
                              color: MatCareTheme.mutedColor(context),
                            ),
                          ),
                        ),
                      ),
                      _contactTile(
                        Icons.local_hospital_outlined,
                        'National emergency response',
                        '999 · Police, fire and ambulance response',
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
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 8,
                            children: [
                              ActionChip(
                                label: const Text('Call 112'),
                                onPressed: () =>
                                    _call('112', 'national emergency response'),
                              ),
                              ActionChip(
                                label: const Text('Call 911'),
                                onPressed: () =>
                                    _call('911', 'national emergency response'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 8,
                            children: [
                              TextButton.icon(
                                onPressed: () => _openSource(_policeSourceUrl),
                                icon: const Icon(Icons.open_in_new, size: 16),
                                label: const Text('Police source'),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _openSource(_ambulanceSourceUrl),
                                icon: const Icon(Icons.open_in_new, size: 16),
                                label: const Text('Ambulance source'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 22),
                    Text(
                      'TRUSTED CONTACT',
                      style: MatCareTheme.fieldLabel.copyWith(
                        color: MatCareTheme.accentTextColor(context),
                      ),
                    ),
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
                                  style: MatCareTheme.tileLabel.copyWith(
                                    color: MatCareTheme.textColor(context),
                                  ),
                                ),
                                subtitle: Text(
                                  'Opens your messaging app. No location is included.',
                                  style: MatCareTheme.captionText.copyWith(
                                    color: MatCareTheme.mutedColor(context),
                                  ),
                                ),
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: MatCareTheme.mutedColor(context),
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
                                  style: MatCareTheme.tileLabel.copyWith(
                                    color: MatCareTheme.textColor(context),
                                  ),
                                ),
                                subtitle: Text(
                                  'Add someone you trust in your profile so they are available here.',
                                  style: MatCareTheme.captionText.copyWith(
                                    color: MatCareTheme.mutedColor(context),
                                  ),
                                ),
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: MatCareTheme.mutedColor(context),
                                ),
                                onTap: () =>
                                    Navigator.of(context).pushNamed('/profile'),
                              ),
                            ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'LOCATION & CARE PROVIDER',
                      style: MatCareTheme.fieldLabel.copyWith(
                        color: MatCareTheme.accentTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _card([
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 2,
                        ),
                        leading: Icon(
                          Icons.location_off_outlined,
                          color: MatCareTheme.warning,
                        ),
                        title: Text(
                          'Location sharing unavailable',
                          style: MatCareTheme.tileLabel.copyWith(
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                        subtitle: Text(
                          'Location services are not connected in this build.',
                          style: MatCareTheme.captionText.copyWith(
                            color: MatCareTheme.mutedColor(context),
                          ),
                        ),
                        trailing: Icon(
                          Icons.info_outline_rounded,
                          color: MatCareTheme.mutedColor(context),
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
                          color: MatCareTheme.mutedColor(context),
                        ),
                        title: Text(
                          'Maternity care provider not configured',
                          style: MatCareTheme.tileLabel.copyWith(
                            color: MatCareTheme.textColor(context),
                          ),
                        ),
                        subtitle: Text(
                          'MatCare has no verified provider contact to show.',
                          style: MatCareTheme.captionText.copyWith(
                            color: MatCareTheme.mutedColor(context),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    Text(
                      'Emergency calls may require mobile network service. Opening the phone or messaging app does not confirm a call or message was completed.',
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                  ],
                  ),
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
          Icon(Icons.location_off_outlined, color: MatCareTheme.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Location sharing is unavailable',
              style: MatCareTheme.captionText.copyWith(
                color: MatCareTheme.textColor(context),
              ),
            ),
          ),
          Icon(
            Icons.info_outline_rounded,
            color: MatCareTheme.mutedColor(context),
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
      'If you believe someone needs immediate help, call local emergency services or seek in-person care now.',
      style: MatCareTheme.bodyText.copyWith(
        color: MatCareTheme.textColor(context),
      ),
    ),
  );

  Widget _statusBanner(String status) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: MatCareTheme.surfaceColor(context),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: MatCareTheme.primaryPink.withValues(alpha: .65),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.info_outline_rounded,
          color: MatCareTheme.accentTextColor(context),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            status,
            style: MatCareTheme.captionText.copyWith(
              color: MatCareTheme.mutedColor(context),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _card(List<Widget> children) => Material(
    color: MatCareTheme.surfaceColor(context),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: MatCareTheme.borderColor(context)),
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
    title: Text(
      title,
      style: MatCareTheme.tileLabel.copyWith(
        color: MatCareTheme.textColor(context),
      ),
    ),
    subtitle: Text(
      subtitle,
      style: MatCareTheme.captionText.copyWith(
        color: MatCareTheme.mutedColor(context),
      ),
    ),
    trailing: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: MatCareTheme.accentTextColor(context),
      ),
      child: Text(action),
    ),
    onTap: onTap,
  );
}
