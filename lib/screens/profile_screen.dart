import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/maternal_profile.dart';
import '../l10n/app_localizations.dart';
import '../repositories/matcare_repositories.dart';
import '../services/onboarding_storage.dart';
import '../services/local_data_storage.dart';
import '../services/clerk_auth_service.dart';
import '../services/auth_notifier.dart';
import '../services/matcare_notification_service.dart';
import '../services/partner_role_controller.dart';
import '../services/partner_service.dart';
import '../services/worker_api_client.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../utils/pregnancy_timeline.dart';

/// Profile data synchronizes with the authenticated backend when available,
/// while safely maintaining local-first storage on the device.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.repository, this.onNavigateTab});

  final UserProfileRepository? repository;

  /// Called when the screen needs to switch to a tab in the parent scaffold.
  /// Tab indices: 0=Home, 1=Journey, 2=FindCare, 3=Health, 4=AICare.
  final ValueChanged<int>? onNavigateTab;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  MaternalProfile? _profile;
  ClerkAuthUser? _clerkUser;
  bool _loading = true, _saving = false;

  UserProfileRepository _resolveRepository() {
    if (widget.repository != null) return widget.repository!;
    if (WorkerApiClient.canUseRemoteApi) {
      return WorkerUserProfileRepository(
        WorkerApiClient(accessToken: () => ClerkAuthService().accessToken()),
      );
    }
    return LocalUserProfileRepository();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    MaternalProfile value;
    ClerkAuthUser? clerkUser;
    try {
      final repo = _resolveRepository();
      value = await repo.getProfile();
    } catch (_) {
      value = await OnboardingStorage.loadProfileDraft();
    }
    if (ClerkAuthService.isAvailable) {
      try {
        clerkUser = await ClerkAuthService().currentUser();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _profile = value;
        _clerkUser = clerkUser;
        _loading = false;
      });
    }
  }

  Future<void> _save(
    MaternalProfile value, {
    String message = 'Changes saved.',
  }) async {
    setState(() => _saving = true);
    try {
      final repo = _resolveRepository();
      await repo.saveProfile(value);
      if (!mounted) return;
      setState(() => _profile = value);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('We could not save those changes. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit() async {
    final p = _profile!;
    final key = GlobalKey<FormState>();
    final name = TextEditingController(text: p.userName ?? '');
    final emergencyName = TextEditingController(
      text: p.emergencyContactName ?? '',
    );
    final emergencyPhone = TextEditingController(
      text: p.emergencyContactPhone ?? '',
    );
    final relationship = TextEditingController(
      text: p.emergencyContactRelationship ?? '',
    );
    final result = await showModalBottomSheet<MaternalProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MatCareTheme.surfaceColor(context),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Form(
          key: key,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit profile',
                  style: MatCareTheme.headlineWhite(fontSize: 25)
                      .copyWith(color: MatCareTheme.textColor(context)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Only share details you are comfortable storing on this device.',
                  style: MatCareTheme.captionText.copyWith(
                    color: MatCareTheme.mutedColor(context),
                  ),
                ),
                const SizedBox(height: 20),
                _field(name, 'Display name', required: true),
                const SizedBox(height: 14),
                Text(
                  'EMERGENCY CONTACT (OPTIONAL)',
                  style: MatCareTheme.fieldLabel,
                ),
                const SizedBox(height: 8),
                _field(emergencyName, 'Contact name'),
                const SizedBox(height: 12),
                _field(emergencyPhone, 'Phone number', phone: true),
                const SizedBox(height: 12),
                _field(relationship, 'Relationship'),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    if (!key.currentState!.validate()) return;
                    Navigator.pop(
                      context,
                      p.copyWith(
                        userName: name.text.trim(),
                        emergencyContactName: emergencyName.text.trim(),
                        emergencyContactPhone: emergencyPhone.text.trim(),
                        emergencyContactRelationship: relationship.text.trim(),
                        emergencyContactProvenance:
                            emergencyName.text.trim().isEmpty
                            ? DataProvenance.skipped
                            : DataProvenance.provided,
                      ),
                    );
                  },
                  child: const Text('Save changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    name.dispose();
    emergencyName.dispose();
    emergencyPhone.dispose();
    relationship.dispose();
    if (result != null) await _save(result);
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool phone = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: phone ? TextInputType.phone : TextInputType.text,
    style: MatCareTheme.inputText.copyWith(
      color: MatCareTheme.textColor(context),
    ),
    decoration: MatCareTheme.inputDecoration(
      context: context,
      hint: 'Enter $label',
    ).copyWith(labelText: label),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (required && text.isEmpty) return '$label is required.';
      if (phone &&
          text.isNotEmpty &&
          !RegExp(r'^[0-9+() -]{7,}$').hasMatch(text)) {
        return 'Enter a valid phone number.';
      }
      return null;
    },
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final p = _profile!;
    final timeline = pregnancyTimelineFor(p);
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
          child: Stack(
            children: [
              ResponsiveContent(
                maxWidth: 760,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    Responsive.pagePadding(context),
                    18,
                    Responsive.pagePadding(context),
                    32,
                  ),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.text('My Profile', 'Wasifu wangu'),
                            style: MatCareTheme.headlineWhite(
                              fontSize: 30,
                            ).copyWith(color: MatCareTheme.textColor(context)),
                          ),
                        ),
                        IconButton(
                          tooltip: context.l10n.text('Settings', 'Mipangilio'),
                          onPressed: () =>
                              Navigator.of(context).pushNamed('/settings'),
                          icon: const Icon(Icons.settings_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _header(p),
                    const SizedBox(height: 26),
                    _section(
                      context.l10n.text(
                        'PERSONAL INFORMATION',
                        'TAARIFA BINAFSI',
                      ),
                      [
                        _row(
                          Icons.person_outline_rounded,
                          context.l10n.text(
                            'Personal details',
                            'Taarifa binafsi',
                          ),
                          _name(p) ??
                              context.l10n.text(
                                'Add your display name',
                                'Ongeza jina lako',
                              ),
                          _edit,
                        ),
                        _row(
                          Icons.emergency_outlined,
                          context.l10n.text(
                            'Emergency contact',
                            'Mawasiliano ya dharura',
                          ),
                          _contact(p),
                          _edit,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _pregnancy(p, timeline),
                    const SizedBox(height: 22),
                    _section(
                      context.l10n.text('NOTIFICATIONS', 'ARIFA'),
                      NotificationPreference.values
                          .map(
                            (item) => _notification(
                              item,
                              p.enabledNotifications.contains(item),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 22),
                    _section(context.l10n.text('PRIVACY', 'FARAGHA'), [
                      _row(
                        Icons.privacy_tip_outlined,
                        context.l10n.text(
                          'Privacy and health data',
                          'Faragha na taarifa za afya',
                        ),
                        context.l10n.text(
                          'How your local profile is handled',
                          'Jinsi taarifa zako zinavyohifadhiwa kwenye kifaa hiki',
                        ),
                        _privacy,
                      ),
                    ]),
                    const SizedBox(height: 22),
                    _section('PARTNER & FAMILY', [
                      _row(
                        Icons.favorite_outline_rounded,
                        'Partner & Family Sharing',
                        'Invite your partner, approve access, and control what is shared',
                        () =>
                            Navigator.of(context).pushNamed('/partner-sharing'),
                      ),
                      _row(Icons.swap_horiz_rounded, 'Open Partner Dashboard', 'Switch to the Partner view or link using an invite code', () async {
                        try {
                          if (WorkerApiClient.canUseRemoteApi) {
                            await PartnerService().updateRole('partner');
                          } else {
                            await matCareRoleController.setRole('partner');
                          }
                        } catch (_) {
                          await matCareRoleController.setRole('partner');
                        }
                        if (context.mounted) {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            '/partner-dashboard',
                            (_) => false,
                          );
                        }
                      }),
                    ]),
                    const SizedBox(height: 22),
                    _section(context.l10n.text('HELP & SUPPORT', 'MSAADA'), [
                      _row(
                        Icons.help_outline_rounded,
                        context.l10n.text('Help and support', 'Usaidizi'),
                        context.l10n.text(
                          'Find answers about using MatCare',
                          'Pata maelezo kuhusu kutumia MatCare',
                        ),
                        () => _info(
                          'Help and support',
                          'Support channels have not been configured in this build.',
                        ),
                      ),
                      _row(
                        Icons.info_outline_rounded,
                        'About MatCare',
                        'Version 0.1.0',
                        () => _info(
                          'About MatCare',
                          'MatCare supports women throughout pregnancy and postpartum recovery.',
                        ),
                      ),
                    ]),
                    const SizedBox(height: 22),
                    _section(
                      context.l10n.text('DATA & ACCOUNT', 'TAARIFA NA AKAUNTI'),
                      [
                        if (!ClerkAuthService.isAvailable)
                          _row(
                            Icons.shield_outlined,
                            context.l10n.text(
                              'On-device privacy',
                              'Hifadhi kwenye kifaa',
                            ),
                            context.l10n.text(
                              'All health and care data is encrypted locally on this phone. No cloud account required.',
                              'Taarifa zote za afya zimehifadhiwa kwa siri kwenye simu hii. Hakuna akaunti inayohitajika.',
                            ),
                            _privacy,
                          )
                        else ...[
                          _row(
                            Icons.manage_accounts_outlined,
                            'Clerk account management',
                            _clerkUser != null
                                ? 'Signed in as ${_clerkUser!.email}'
                                : 'Manage security, email, and social accounts',
                            () async {
                              try {
                                await ClerkAuthService().openUserProfile();
                              } catch (_) {}
                            },
                          ),
                          _row(
                            Icons.logout_rounded,
                            context.l10n.text('Log out', 'Toka kwenye akaunti'),
                            _clerkUser != null
                                ? 'Sign out of ${_clerkUser!.email}'
                                : context.l10n.text(
                                    'Sign out of your MatCare account',
                                    'Toka kwenye akaunti yako ya MatCare',
                                  ),
                            _logOut,
                          ),
                        ],
                        _row(
                          Icons.delete_forever_outlined,
                          'Delete local MatCare data',
                          'Remove profile, tracker entries and preferences from this device',
                          _deleteProfile,
                          destructive: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              if (_saving)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0x55000000),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(MaternalProfile p) {
    final name = _clerkUser?.name ?? _name(p);
    final initial = name?.isNotEmpty == true ? name![0].toUpperCase() : null;
    final hasAvatar =
        _clerkUser?.imageUrl != null && _clerkUser!.imageUrl!.isNotEmpty;

    return Material(
      color: MatCareTheme.surfaceColor(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: MatCareTheme.borderColor(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 29,
              backgroundColor: MatCareTheme.primaryPink.withValues(alpha: .2),
              backgroundImage: hasAvatar
                  ? NetworkImage(_clerkUser!.imageUrl!)
                  : null,
              child: hasAvatar
                  ? null
                  : (initial == null
                        ? const Icon(
                            Icons.person_rounded,
                            color: MatCareTheme.primaryPink,
                          )
                        : Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 24,
                              color: MatCareTheme.primaryPink,
                              fontWeight: FontWeight.bold,
                            ),
                          )),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name ?? 'Your profile',
                    style: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (_clerkUser?.email.isNotEmpty == true)
                    Text(
                      _clerkUser!.email,
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.accentTextColor(context),
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  else
                    Text(
                      'Personal details stay private on this device.',
                      style: MatCareTheme.captionText.copyWith(
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
                ],
              ),
            ),
            TextButton(onPressed: _edit, child: const Text('Edit')),
          ],
        ),
      ),
    );
  }

  Widget _pregnancy(MaternalProfile p, PregnancyTimeline? timeline) {
    final hasDates =
        timeline != null || p.dueDate != null || p.lastMenstrualPeriod != null;
    return _section('PREGNANCY JOURNEY', [
      _row(
        Icons.favorite_outline_rounded,
        'Pregnancy profile',
        timeline == null
            ? 'Optional — add this during health onboarding'
            : 'Week ${timeline.week}, ${timeline.trimester}',
        () {
          // Pop profile screen back to the scaffold, then switch to Journey tab.
          Navigator.of(context).pop();
          widget.onNavigateTab?.call(1);
        },
      ),
      if (hasDates && timeline?.dueDate != null)
        _display(
          'Estimated due date',
          DateFormat('d MMMM y').format(timeline!.dueDate!),
        ),
      if (hasDates)
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
          child: Text(
            'Pregnancy timing is based only on information you provided.',
            style: MatCareTheme.captionText.copyWith(
              color: MatCareTheme.mutedColor(context),
            ),
          ),
        ),
    ]);
  }

  Widget _notification(NotificationPreference item, bool on) =>
      SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
        secondary: const Icon(
          Icons.notifications_outlined,
          color: MatCareTheme.primaryPink,
        ),
        title: Text(
          item.display,
          style: MatCareTheme.tileLabel.copyWith(
            color: MatCareTheme.textColor(context),
          ),
        ),
        subtitle: Text(
          on ? 'Enabled on this device' : 'Off',
          style: MatCareTheme.captionText.copyWith(
            color: MatCareTheme.mutedColor(context),
          ),
        ),
        value: on,
        onChanged: (value) {
          final choices = Set<NotificationPreference>.from(
            _profile!.enabledNotifications,
          );
          value ? choices.add(item) : choices.remove(item);
          _save(
            _profile!.copyWith(
              enabledNotifications: choices,
              notificationProvenance: DataProvenance.provided,
            ),
            message: 'Notification preference updated.',
          );
        },
      );
  Widget _section(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: MatCareTheme.fieldLabel),
      const SizedBox(height: 9),
      Material(
        color: MatCareTheme.surfaceColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: MatCareTheme.borderColor(context)),
        ),
        child: Column(children: children),
      ),
    ],
  );
  Widget _row(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool destructive = false,
  }) => ListTile(
    leading: Icon(
      icon,
      color: destructive ? MatCareTheme.emergency : MatCareTheme.primaryPink,
    ),
    title: Text(
      title,
      style: TextStyle(
        color: destructive
            ? MatCareTheme.emergency
            : MatCareTheme.textColor(context),
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
    subtitle: Text(
      subtitle,
      style: MatCareTheme.captionText.copyWith(
        color: MatCareTheme.mutedColor(context),
      ),
    ),
    trailing: Icon(
      Icons.chevron_right_rounded,
      color: MatCareTheme.mutedColor(context),
    ),
    onTap: onTap,
  );
  Widget _display(String label, String value) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 2, 18, 15),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: MatCareTheme.captionText.copyWith(
              color: MatCareTheme.mutedColor(context),
            ),
          ),
        ),
        Text(
          value,
          style: MatCareTheme.tileLabel.copyWith(
            color: MatCareTheme.textColor(context),
          ),
        ),
      ],
    ),
  );
  String? _name(MaternalProfile p) =>
      p.userName?.trim().isEmpty == false ? p.userName!.trim() : null;
  String _contact(MaternalProfile p) =>
      p.emergencyContactName?.trim().isEmpty == false
      ? p.emergencyContactName!.trim()
      : 'Not added';

  Future<void> _logOut() async {
    if (ClerkAuthService.isAvailable) {
      try {
        await MatCareNotificationService.instance.unregisterCurrentDevice();
        await AuthNotifier.instance.signOut();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error is WorkerApiException
                    ? 'Could not disconnect this device from notifications before signing out. ${error.message}'
                    : 'Could not sign out. Check your connection and try again.',
              ),
            ),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      ClerkAuthService.isAvailable ? '/login' : '/onboarding',
      (_) => false,
    );
  }

  Future<void> _deleteProfile() async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete local MatCare data?'),
            content: const Text(
              'This permanently removes your MatCare profile, health records, checklists and language preference saved on this device. Uploaded cloud documents are separate and are not deleted.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete local data'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      await LocalDataStorage.deleteAll();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not delete all local data. Please try again.'),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      ClerkAuthService.isAvailable ? '/login' : '/onboarding',
      (_) => false,
    );
  }

  void _privacy() => _info(
    'Privacy and health data',
    'Profile, pregnancy, and tracker details are encrypted in Android Keystore-backed storage or Apple Keychain on this device. Existing records are moved from app preferences into secure storage as you use the app. If you sign in and account sync is configured, your pregnancy profile and weight may also be stored with your MatCare account. Medical documents you upload are stored separately in private account-linked cloud storage and can be deleted from Health. Android backup is disabled, and Apple Keychain items are configured not to migrate to another device. Before replacing or erasing a device, create an encrypted backup in Settings and keep its password somewhere safe. When account deletion is enabled for your build, Settings can request removal of account-linked data and local data. If that option is unavailable, the account and its cloud data have not been changed.',
  );
  void _info(String title, String message) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
