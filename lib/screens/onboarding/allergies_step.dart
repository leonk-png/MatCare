import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 3 of 8 — Known allergies.
class AllergiesStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const AllergiesStep({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  @override
  State<AllergiesStep> createState() => _AllergiesStepState();
}

class _AllergiesStepState extends State<AllergiesStep> {
  late TextEditingController _allergiesController;

  @override
  void initState() {
    super.initState();
    _allergiesController = TextEditingController(
      text: widget.profile.allergiesText ?? '',
    );
  }

  @override
  void dispose() {
    _allergiesController.dispose();
    super.dispose();
  }

  void _notify() {
    final text = _allergiesController.text.trim();
    final updated = widget.profile.copyWith(
      allergiesText: text.isEmpty ? null : text,
      allergiesProvenance: text.isNotEmpty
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
            'List any medication, food, or environmental allergies. Leave blank if none.',
            style: MatCareTheme.bodySecondary,
          ),
          const SizedBox(height: 28),
          FormInput(
            label: 'Allergies',
            hint: 'e.g. Penicillin, peanuts, latex...',
            controller: _allergiesController,
            maxLines: 5,
            onChanged: (_) => _notify(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: MatCareTheme.mutedColor(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'If you do not have any known allergies, you can safely skip or leave this blank.',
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
