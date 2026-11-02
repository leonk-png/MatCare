import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 6 of 8 — Blood type selection.
class BloodTypeStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const BloodTypeStep({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  @override
  State<BloodTypeStep> createState() => _BloodTypeStepState();
}

class _BloodTypeStepState extends State<BloodTypeStep> {
  BloodType? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.profile.bloodType;
  }

  void _onSelect(String typeDisplay) {
    BloodType? match;
    for (final bt in BloodType.values) {
      if (bt.display == typeDisplay) {
        match = bt;
        break;
      }
    }

    setState(() {
      _selected = match;
    });

    final updated = widget.profile.copyWith(
      bloodType: match,
      bloodTypeProvenance: match == BloodType.unknown
          ? DataProvenance.unknown
          : (match != null ? DataProvenance.provided : DataProvenance.skipped),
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
            "Select your blood type, or choose Unknown if you're unsure.",
            style: MatCareTheme.bodySecondary,
          ),
          const SizedBox(height: 32),

          BloodTypeGrid(
            selectedType: _selected?.display,
            onSelect: _onSelect,
          ),

          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MatCareTheme.inputSurface,
              borderRadius: MatCareTheme.tileRadius,
              border: Border.all(color: MatCareTheme.border, width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 20,
                  color: MatCareTheme.primaryPink,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Knowing your blood type and Rh factor helps your healthcare team prevent complications like Rh incompatibility during delivery.',
                    style: MatCareTheme.captionText.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
