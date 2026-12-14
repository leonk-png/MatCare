import 'package:flutter/material.dart';

import '../../models/partner_models.dart';
import '../../services/clerk_auth_service.dart';
import '../../services/partner_service.dart';
import '../../services/worker_api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import 'partner_dashboard_tabs.dart';
import 'partner_journey_and_profile_tabs.dart';
import 'partner_secondary_tabs.dart';

/// Responsive Partner Portal shell with the 5 primary navigation sections:
/// 0: Home
/// 1: Journey ("Partner's Pregnancy Journey")
/// 2: Baby (Baby Development)
/// 3: Notifications
/// 4: Profile (Partner Profile & Settings)
class PartnerNavigationScaffold extends StatefulWidget {
  const PartnerNavigationScaffold({
    super.key,
    this.initialIndex = 0,
    this.service,
  });

  final int initialIndex;
  final PartnerService? service;

  @override
  State<PartnerNavigationScaffold> createState() =>
      _PartnerNavigationScaffoldState();
}

class _PartnerNavigationScaffoldState extends State<PartnerNavigationScaffold> {
  late final PartnerService _service = widget.service ?? PartnerService();
  final _inviteCodeController = TextEditingController();

  late int _selectedIndex;
  bool _loading = true;
  bool _joining = false;
  String? _error;

  PartnerDashboardData? _dashboard;
  List<PartnerLink> _myLinks = [];
  ClerkAuthUser? _user;

  static const _navItems = <({String label, IconData icon})>[
    (label: 'Home', icon: Icons.home_rounded),
    (label: 'Journey', icon: Icons.timeline_rounded),
    (label: 'Baby', icon: Icons.child_care_rounded),
    (label: 'Notifications', icon: Icons.notifications_rounded),
    (label: 'Profile', icon: Icons.person_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex.clamp(0, _navItems.length - 1);
    _loadAll();
  }

  @override
  void dispose() {
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      ClerkAuthUser? user;
      if (ClerkAuthService.isAvailable) {
        try {
          user = await ClerkAuthService().currentUser();
        } catch (_) {}
      }
      if (!WorkerApiClient.canUseRemoteApi) {
        if (!mounted) return;
        setState(() {
          _user = user;
          _loading = false;
          _error =
              'Sign in with an active backend connection to access the Partner Dashboard.';
        });
        return;
      }

      PartnerDashboardData? dashboard;
      List<PartnerLink> myLinks = [];
      Object? primaryError;

      try {
        dashboard = await _service.fetchDashboard();
      } catch (e) {
        primaryError = e;
      }

      try {
        myLinks = await _service.listMyPartnerLinks();
      } catch (e) {
        primaryError ??= e;
      }

      if (!mounted) return;
      setState(() {
        _user = user;
        _dashboard = dashboard;
        _myLinks = myLinks;
        _loading = false;
        _error = dashboard == null ? primaryError?.toString() : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _joinWithCode() async {
    final code = _inviteCodeController.text.trim();
    if (code.length < 4 || _joining) return;
    setState(() => _joining = true);
    try {
      await _service.joinWithCode(code);
      if (!mounted) return;
      _inviteCodeController.clear();
      setState(() => _joining = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Connection requested! Waiting for your partner to approve.',
          ),
        ),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      setState(() => _joining = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: MatCareTheme.emergencyButton,
        ),
      );
    }
  }

  Future<void> _acceptInvite(PartnerLink link) async {
    if (_joining) return;
    setState(() => _joining = true);
    try {
      await _service.acceptInvite(link.id);
      if (!mounted) return;
      setState(() => _joining = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Connection requested! Waiting for your partner to approve.',
          ),
        ),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      setState(() => _joining = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: MatCareTheme.emergencyButton,
        ),
      );
    }
  }

  Future<void> _markNotificationRead(String id) async {
    try {
      await _service.markNotificationRead(id);
      await _loadAll();
    } catch (_) {}
  }

  Future<void> _markAllNotificationsRead() async {
    try {
      await _service.markAllNotificationsRead();
      await _loadAll();
    } catch (_) {}
  }

  void _selectIndex(int index) {
    if (index < 0 || index >= _navItems.length) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopOrTablet = !Responsive.isMobile(context);
    final isExtended = Responsive.isDesktop(context);
    final bg = MatCareTheme.pageColor(context);
    final surface = MatCareTheme.surfaceColor(context);
    final border = MatCareTheme.borderColor(context);
    final partnerName = _user?.name ?? _dashboard?.link?.partnerName ?? 'Partner';
    final unreadCount = _dashboard?.unreadNotificationCount ?? 0;

    final body = _buildBody(partnerName);

    if (isDesktopOrTablet) {
      return Scaffold(
        backgroundColor: bg,
        body: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: surface,
                border: Border(right: BorderSide(color: border)),
              ),
              child: SafeArea(
                right: false,
                child: NavigationRail(
                  backgroundColor: Colors.transparent,
                  extended: isExtended,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectIndex,
                  indicatorColor:
                      MatCareTheme.primaryPink.withValues(alpha: 0.14),
                  selectedIconTheme:
                      const IconThemeData(color: MatCareTheme.primaryPink),
                  selectedLabelTextStyle: const TextStyle(
                    color: MatCareTheme.primaryPink,
                    fontWeight: FontWeight.w700,
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                    child: Column(
                      children: [
                        Image.asset(
                          'logo.png',
                          width: 36,
                          height: 36,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.favorite_rounded,
                            color: MatCareTheme.primaryPink,
                            size: 32,
                          ),
                        ),
                        if (isExtended) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'MatCare Partner',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  destinations: [
                    for (var i = 0; i < _navItems.length; i++)
                      NavigationRailDestination(
                        icon: i == 3 && unreadCount > 0
                            ? Badge.count(
                                count: unreadCount,
                                child: Icon(_navItems[i].icon),
                              )
                            : Icon(_navItems[i].icon),
                        label: Text(_navItems[i].label),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  _DesktopTopBar(
                    title: _navItems[_selectedIndex].label,
                    partnerName: partnerName,
                    unreadCount: unreadCount,
                    onNotificationsTap: () => _selectIndex(3),
                    onRefresh: _loadAll,
                  ),
                  Expanded(
                    child: ResponsiveContent(maxWidth: 1080, child: body),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Mobile layout with BottomNavigationBar (5 items: Home, Journey, Baby, Notifications, Profile)
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: Text(_navItems[_selectedIndex].label),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => _selectIndex(3),
            icon: unreadCount > 0
                ? Badge.count(
                    count: unreadCount,
                    child: const Icon(Icons.notifications_outlined),
                  )
                : const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAll,
        color: MatCareTheme.primaryPink,
        child: body,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectIndex,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline_rounded),
            label: 'Journey',
          ),
          const NavigationDestination(
            icon: Icon(Icons.child_care_outlined),
            selectedIcon: Icon(Icons.child_care_rounded),
            label: 'Baby',
          ),
          NavigationDestination(
            icon: unreadCount > 0
                ? Badge.count(
                    count: unreadCount,
                    child: const Icon(Icons.notifications_outlined),
                  )
                : const Icon(Icons.notifications_outlined),
            selectedIcon: const Icon(Icons.notifications_rounded),
            label: 'Notifications',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildBody(String partnerName) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: MatCareTheme.primaryPink),
      );
    }
    // Profile & Notifications remain accessible even before linking or when offline!
    if (_selectedIndex == 3 && (_dashboard == null || !_dashboard!.connected)) {
      return PartnerNotificationsTab(
        notifications: _dashboard?.notifications ?? const [],
        onMarkRead: _markNotificationRead,
        onMarkAllRead: _markAllNotificationsRead,
      );
    }
    if (_selectedIndex == 4) {
      return PartnerProfileTab(
        dashboard: _dashboard,
        partnerName: partnerName,
        partnerEmail: _user?.email,
        partnerAvatarUrl: _user?.imageUrl,
        service: _service,
        onRefresh: _loadAll,
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: MatCareTheme.mutedColor(context),
              ),
              const SizedBox(height: 12),
              Text(
                'Unable to load Partner Dashboard',
                style: TextStyle(
                  color: MatCareTheme.textColor(context),
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: MatCareTheme.mutedColor(context)),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _loadAll, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    // Profile & Notifications handled above.
    final dash = _dashboard;
    if (dash == null || !dash.connected) {
      return _UnlinkedPartnerView(
        inviteCodeController: _inviteCodeController,
        joining: _joining,
        myLinks: _myLinks,
        onJoin: _joinWithCode,
        onAcceptInvite: _acceptInvite,
        onRefresh: _loadAll,
      );
    }

    return switch (_selectedIndex) {
      0 => PartnerDashboardHomeTab(
          dashboard: dash,
          partnerName: partnerName,
          partnerAvatarUrl: _user?.imageUrl,
          onNavigate: _selectIndex,
        ),
      1 => PartnerJourneyTab(
          dashboard: dash,
          onNavigateToBaby: () => _selectIndex(2),
        ),
      2 => PartnerBabyTab(dashboard: dash),
      3 => PartnerNotificationsTab(
          notifications: dash.notifications,
          onMarkRead: _markNotificationRead,
          onMarkAllRead: _markAllNotificationsRead,
        ),
      4 => PartnerProfileTab(
          dashboard: dash,
          partnerName: partnerName,
          partnerEmail: _user?.email,
          partnerAvatarUrl: _user?.imageUrl,
          service: _service,
          onRefresh: _loadAll,
        ),
      _ => PartnerDashboardHomeTab(
          dashboard: dash,
          partnerName: partnerName,
          partnerAvatarUrl: _user?.imageUrl,
          onNavigate: _selectIndex,
        ),
    };
  }
}

class _DesktopTopBar extends StatelessWidget {
  const _DesktopTopBar({
    required this.title,
    required this.partnerName,
    required this.unreadCount,
    required this.onNotificationsTap,
    required this.onRefresh,
  });

  final String title;
  final String partnerName;
  final int unreadCount;
  final VoidCallback onNotificationsTap;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        border: Border(
          bottom: BorderSide(color: MatCareTheme.borderColor(context)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: MatCareTheme.textColor(context),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: onNotificationsTap,
            icon: unreadCount > 0
                ? Badge.count(
                    count: unreadCount,
                    child: const Icon(Icons.notifications_outlined),
                  )
                : const Icon(Icons.notifications_outlined),
          ),
          const SizedBox(width: 8),
          Chip(
            avatar: CircleAvatar(
              backgroundColor: MatCareTheme.primaryPink,
              child: Text(
                partnerName.isNotEmpty ? partnerName[0].toUpperCase() : 'P',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            label: Text(partnerName),
          ),
        ],
      ),
    );
  }
}

class _UnlinkedPartnerView extends StatelessWidget {
  const _UnlinkedPartnerView({
    required this.inviteCodeController,
    required this.joining,
    required this.myLinks,
    required this.onJoin,
    required this.onAcceptInvite,
    required this.onRefresh,
  });

  final TextEditingController inviteCodeController;
  final bool joining;
  final List<PartnerLink> myLinks;
  final VoidCallback onJoin;
  final ValueChanged<PartnerLink> onAcceptInvite;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final pending = myLinks.where((l) => l.isPendingApproval).toList();
    final invitations = myLinks.where((l) => l.isPendingPartner).toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(
        Responsive.pagePadding(context),
        20,
        Responsive.pagePadding(context),
        32,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: MatCareTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: MatCareTheme.borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.favorite_rounded,
                color: MatCareTheme.primaryPink,
                size: 36,
              ),
              const SizedBox(height: 12),
              Text(
                'Connect to Your Pregnant Partner',
                style: TextStyle(
                  color: MatCareTheme.textColor(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter the 8-character invitation code shared from her MatCare app. She will approve your request before any pregnancy or health details become visible.',
                style: TextStyle(
                  color: MatCareTheme.mutedColor(context),
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: inviteCodeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Invitation Code',
                  hintText: 'e.g. AB12CD34',
                  prefixIcon: Icon(Icons.vpn_key_rounded),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: joining ? null : onJoin,
                  child: joining
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Request Connection'),
                ),
              ),
            ],
          ),
        ),
        if (invitations.isNotEmpty) ...[
          const SizedBox(height: 18),
          for (final invite in invitations)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MatCareTheme.primaryPink.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: MatCareTheme.primaryPink.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Invitation from ${invite.motherName ?? 'Your Partner'}',
                    style: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'You were invited as ${invite.relationshipLabel}. Accept to send an approval request.',
                    style: TextStyle(
                      color: MatCareTheme.mutedColor(context),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: joining ? null : () => onAcceptInvite(invite),
                    style: FilledButton.styleFrom(
                      backgroundColor: MatCareTheme.primaryPink,
                    ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Accept & Request Approval'),
                  ),
                ],
              ),
            ),
        ],
        if (pending.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MatCareTheme.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: MatCareTheme.warning.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Waiting for Approval',
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your request to connect with ${pending.first.motherName ?? 'your partner'} (code ${pending.first.inviteCode}) is pending her approval.',
                  style: TextStyle(
                    color: MatCareTheme.mutedColor(context),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Check Approval Status'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}