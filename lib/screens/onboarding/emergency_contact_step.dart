import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 7 of 8 — Emergency contact information.
class EmergencyContactStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const EmergencyContactStep({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  @override
  State<EmergencyContactStep> createState() => _EmergencyContactStepState();
}

class _EmergencyContactStepState extends State<EmergencyContactStep> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _relationshipController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.profile.emergencyContactName ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.profile.emergencyContactPhone ?? '',
    );
    _relationshipController = TextEditingController(
      text: widget.profile.emergencyContactRelationship ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  void _notify() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final rel = _relationshipController.text.trim();

    final hasData = name.isNotEmpty || phone.isNotEmpty;

    final updated = widget.profile.copyWith(
      emergencyContactName: name.isEmpty ? null : name,
      emergencyContactPhone: phone.isEmpty ? null : phone,
      emergencyContactRelationship: rel.isEmpty ? null : rel,
      emergencyContactProvenance: hasData
          ? DataProvenance.provided
          : DataProvenance.skipped,
    );
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            'Who should we contact in an emergency?',
            style: MatCareTheme.bodySecondary,
          ),
          const SizedBox(height: 28),

          FormInput(
            label: 'Full Name',
            hint: 'e.g. David Mwangi',
            controller: _nameController,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _notify(),
          ),

          const SizedBox(height: 20),

          FormInput(
            label: 'Phone Number',
            hint: '+254 712 345 678',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _notify(),
          ),

          const SizedBox(height: 20),

          FormInput(
            label: 'Relationship (Optional)',
            hint: 'e.g. Partner, Mother, Sister...',
            controller: _relationshipController,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            onChanged: (_) => _notify(),
          ),

          const SizedBox(height: 20),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.privacy_tip_outlined,
                size: 16,
                color: MatCareTheme.mutedColor(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your contact is saved in this device’s app storage. MatCare does not encrypt this local entry or automatically share it with emergency responders.',
                  style: MatCareTheme.captionText,
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
