import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/partner_models.dart';
import '../../services/partner_service.dart';
import '../../services/worker_api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

/// Mother-controlled Partner Linking & Granular Data Sharing screen.
///
/// Allows the pregnant woman to invite her partner via code/email,
/// approve incoming partner requests, toggle exact health/appointment
/// permissions, and revoke access at any time.
class MotherPartnerSharingScreen extends StatefulWidget {
  const MotherPartnerSharingScreen({super.key, this.service});

  final PartnerService? service;

  @override
  State<MotherPartnerSharingScreen> createState() =>
      _MotherPartnerSharingScreenState();
}

class _MotherPartnerSharingScreenState
    extends State<MotherPartnerSharingScreen> {
  late final PartnerService _service = widget.service ?? PartnerService();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  String _relationship = 'Husband';

  List<PartnerLink> _links = [];
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  static const _relationships = ['Husband', 'Spouse', 'Partner', 'Family'];

  @override
  void initState() {
    super.initState();
    _loadLinks();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadLinks() async {
    if (!WorkerApiClient.canUseRemoteApi) {
      setState(() {
        _loading = false;
        _error =
            'Sign in with an active backend connection to manage partner access.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final links = await _service.listMotherLinks();
      if (!mounted) return;
      setState(() {
        _links = links;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _createInvite() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final created = await _service.createInvite(
        invitedEmail: _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        invitedPhone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        relationshipLabel: _relationship,
      );
      if (!mounted) return;
      _emailController.clear();
      _phoneController.clear();
      setState(() {
        _links = [created, ..._links];
        _submitting = false;
      });
      _showSnack(
        'Invitation code ${created.inviteCode} created. Share it with your $_relationship.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _approveLink(PartnerLink link) async {
    setState(() => _submitting = true);
    try {
      final updated = await _service.approveLink(link.id);
      if (!mounted) return;
      setState(() {
        _links = _links.map((l) => l.id == updated.id ? updated : l).toList();
        _submitting = false;
      });
      _showSnack('Partner connection approved.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _declineLink(PartnerLink link) async {
    setState(() => _submitting = true);
    try {
      final updated = await _service.declineLink(link.id);
      if (!mounted) return;
      setState(() {
        _links = _links.map((l) => l.id == updated.id ? updated : l).toList();
        _submitting = false;
      });
      _showSnack('Partner connection request declined.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _revokeLink(PartnerLink link) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke partner access?'),
        content: Text(
          'Your ${link.relationshipLabel.toLowerCase()} will immediately lose access to your pregnancy overview, appointments, and shared health records.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MatCareTheme.emergencyButton,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Revoke Access'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _submitting = true);
    try {
      final updated = await _service.revokeLink(link.id);
      if (!mounted) return;
      setState(() {
        _links = _links.map((l) => l.id == updated.id ? updated : l).toList();
        _submitting = false;
      });
      _showSnack('Partner access has been revoked.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _updatePermission(
    PartnerLink link,
    PartnerPermissions next,
  ) async {
    try {
      final updated = await _service.updatePermissions(link.id, next);
      if (!mounted) return;
      setState(() {
        _links = _links.map((l) => l.id == updated.id ? updated : l).toList();
      });
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? MatCareTheme.emergencyButton : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = MatCareTheme.pageColor(context);
    final surface = MatCareTheme.surfaceColor(context);
    final border = MatCareTheme.borderColor(context);
    final text = MatCareTheme.textColor(context);
    final muted = MatCareTheme.mutedColor(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text('Partner & Family Sharing'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadLinks,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ResponsiveContent(
        maxWidth: 820,
        child: RefreshIndicator(
          onRefresh: _loadLinks,
          color: MatCareTheme.primaryPink,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              Responsive.pagePadding(context),
              12,
              Responsive.pagePadding(context),
              32,
            ),
            children: [
              // Privacy assurance banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: MatCareTheme.primaryPink.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: MatCareTheme.primaryPink.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      color: MatCareTheme.primaryPink,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'You are always in control',
                            style: TextStyle(
                              color: text,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Partners can only view information after you approve their connection, and only the exact categories you enable.',
                            style: TextStyle(
                              color: muted,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Invite card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invite your partner',
                      style: TextStyle(
                        color: text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Generate a secure 8-character invite code. Your partner signs in, enters the code, and waits for your approval.',
                      style: TextStyle(color: muted, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _relationships.map((rel) {
                        final selected = _relationship == rel;
                        return ChoiceChip(
                          label: Text(rel),
                          selected: selected,
                          onSelected: (_) => setState(() => _relationship = rel),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Partner email (optional)',
                        hintText: 'partner@example.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Partner phone number (optional)',
                        hintText: '+254 712 345 678',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : _createInvite,
                        icon: _submitting
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Generate Invite Code'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'Linked Partners & Invitations',
                style: TextStyle(
                  color: text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: MatCareTheme.primaryPink,
                    ),
                  ),
                )
              else if (_error != null)
                _StateBox(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load partner links',
                  message: _error!,
                  actionLabel: 'Retry',
                  onAction: _loadLinks,
                )
              else if (_links.isEmpty)
                const _StateBox(
                  icon: Icons.favorite_border_rounded,
                  title: 'No partner connected yet',
                  message:
                      'Generate an invitation code above to invite your husband, spouse, or support partner.',
                )
              else
                ..._links.map((link) => _PartnerLinkCard(
                      link: link,
                      submitting: _submitting,
                      onCopyCode: () async {
                        await Clipboard.setData(
                          ClipboardData(text: link.inviteCode),
                        );
                        if (mounted) {
                          _showSnack('Copied invite code ${link.inviteCode}');
                        }
                      },
                      onApprove: () => _approveLink(link),
                      onDecline: () => _declineLink(link),
                      onRevoke: () => _revokeLink(link),
                      onPermissionsChanged: (next) =>
                          _updatePermission(link, next),
                    )),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerLinkCard extends StatelessWidget {
  const _PartnerLinkCard({
    required this.link,
    required this.submitting,
    required this.onCopyCode,
    required this.onApprove,
    required this.onDecline,
    required this.onRevoke,
    required this.onPermissionsChanged,
  });

  final PartnerLink link;
  final bool submitting;
  final VoidCallback onCopyCode;
  final VoidCallback onApprove;
  final VoidCallback onDecline;
  final VoidCallback onRevoke;
  final ValueChanged<PartnerPermissions> onPermissionsChanged;

  @override
  Widget build(BuildContext context) {
    final surface = MatCareTheme.surfaceColor(context);
    final border = MatCareTheme.borderColor(context);
    final text = MatCareTheme.textColor(context);
    final muted = MatCareTheme.mutedColor(context);

    final (statusLabel, statusColor) = switch (link.status) {
      'approved' => ('Approved & Active', MatCareTheme.successColor(context)),
      'pending_approval' => ('Needs Your Approval', MatCareTheme.warning),
      'pending_partner' => ('Waiting for Partner', MatCareTheme.primaryPink),
      _ => ('Revoked', muted),
    };

    final p = link.permissions;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: link.isPendingApproval ? MatCareTheme.warning : border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    MatCareTheme.primaryPink.withValues(alpha: 0.14),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: MatCareTheme.primaryPink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      link.partnerName ??
                          link.invitedEmail ??
                          link.relationshipLabel,
                      style: TextStyle(
                        color: text,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${link.relationshipLabel} • Code: ${link.inviteCode}',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!link.isRevoked)
                OutlinedButton.icon(
                  onPressed: onCopyCode,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text('Copy ${link.inviteCode}'),
                ),
              if (link.isPendingApproval) ...[
                FilledButton.icon(
                  onPressed: submitting ? null : onApprove,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text('Approve Partner'),
                ),
                OutlinedButton.icon(
                  onPressed: submitting ? null : onDecline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MatCareTheme.emergencyButton,
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Decline'),
                ),
              ],
              if (!link.isRevoked)
                TextButton.icon(
                  onPressed: submitting ? null : onRevoke,
                  icon: Icon(
                    Icons.link_off_rounded,
                    size: 18,
                    color: MatCareTheme.errorColor(context),
                  ),
                  label: Text(
                    'Revoke',
                    style: TextStyle(color: MatCareTheme.errorColor(context)),
                  ),
                ),
            ],
          ),
          if (!link.isRevoked) ...[
            const Divider(height: 24),
            Text(
              'What your partner can view (read-only)',
              style: TextStyle(
                color: text,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            _PermissionSwitch(
              title: 'Pregnancy Week & Trimester',
              value: p.sharePregnancyOverview,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(sharePregnancyOverview: v)),
            ),
            _PermissionSwitch(
              title: 'Estimated Delivery Date',
              value: p.shareEstimatedDueDate,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareEstimatedDueDate: v)),
            ),
            _PermissionSwitch(
              title: 'Pregnancy Milestones',
              value: p.shareMilestones,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareMilestones: v)),
            ),
            _PermissionSwitch(
              title: 'Nutrition & Pregnancy Education',
              value: p.shareNutrition,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareNutrition: v)),
            ),
            _PermissionSwitch(
              title: 'Antenatal Appointments & Reminders',
              value: p.shareAppointments,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareAppointments: v)),
            ),
            _PermissionSwitch(
              title: 'Baby Development & Milestones',
              value: p.shareBabyDevelopment,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareBabyDevelopment: v)),
            ),
            _PermissionSwitch(
              title: 'Blood Pressure Readings',
              value: p.shareBloodPressure,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareBloodPressure: v)),
            ),
            _PermissionSwitch(
              title: 'Weight Tracking',
              value: p.shareWeight,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareWeight: v)),
            ),
            _PermissionSwitch(
              title: 'Blood Sugar Readings',
              value: p.shareBloodSugar,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareBloodSugar: v)),
            ),
            _PermissionSwitch(
              title: 'Recorded Symptoms',
              value: p.shareSymptoms,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareSymptoms: v)),
            ),
            _PermissionSwitch(
              title: 'Mood Updates',
              value: p.shareMood,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareMood: v)),
            ),
            _PermissionSwitch(
              title: 'Health Alerts & Recommendations',
              value: p.shareHealthUpdates,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareHealthUpdates: v)),
            ),
            _PermissionSwitch(
              title: 'Recent Clinic Visit Summaries',
              value: p.shareVisitSummaries,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareVisitSummaries: v)),
            ),
            _PermissionSwitch(
              title: 'Selected Medical Information (Records)',
              value: p.shareMedicalInfo,
              onChanged: (v) =>
                  onPermissionsChanged(p.copyWith(shareMedicalInfo: v)),
            ),
          ],
        ],
      ),
    );
  }
}

class _PermissionSwitch extends StatelessWidget {
  const _PermissionSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeTrackColor: MatCareTheme.primaryPink,
      title: Text(
        title,
        style: TextStyle(
          color: MatCareTheme.textColor(context),
          fontSize: 13.5,
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _StateBox extends StatelessWidget {
  const _StateBox({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final surface = MatCareTheme.surfaceColor(context);
    final border = MatCareTheme.borderColor(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: MatCareTheme.mutedColor(context)),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: MatCareTheme.textColor(context),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MatCareTheme.mutedColor(context),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
