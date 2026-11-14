import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 2 of 8 — Pre-existing conditions.
class ConditionsStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const ConditionsStep({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  @override
  State<ConditionsStep> createState() => _ConditionsStepState();
}

class _ConditionsStepState extends State<ConditionsStep> {
  late Set<PreExistingCondition> _selected;
  late TextEditingController _otherController;

  static const List<PreExistingCondition> _availableConditions = [
    PreExistingCondition.gestationalDiabetes,
    PreExistingCondition.hypertension,
    PreExistingCondition.anaemia,
    PreExistingCondition.thyroidDisorder,
    PreExistingCondition.asthma,
    PreExistingCondition.heartCondition,
    PreExistingCondition.none,
  ];

  @override
  void initState() {
    super.initState();
    _selected = Set.from(widget.profile.conditions);
    _otherController = TextEditingController(
      text: widget.profile.otherConditionDetail ?? '',
    );
  }

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  void _notify() {
    final otherText = _otherController.text.trim();
    final hasSelection = _selected.isNotEmpty || otherText.isNotEmpty;

    final updated = widget.profile.copyWith(
      conditions: _selected,
      otherConditionDetail: otherText.isEmpty ? null : otherText,
      conditionsProvenance: hasSelection
          ? DataProvenance.provided
          : DataProvenance.skipped,
    );
    widget.onChanged(updated);
  }

  void _toggleCondition(PreExistingCondition condition) {
    setState(() {
      if (condition == PreExistingCondition.none) {
        if (_selected.contains(PreExistingCondition.none)) {
          _selected.remove(PreExistingCondition.none);
        } else {
          _selected.clear();
          _selected.add(PreExistingCondition.none);
        }
      } else {
        _selected.remove(PreExistingCondition.none);
        if (_selected.contains(condition)) {
          _selected.remove(condition);
        } else {
          _selected.add(condition);
        }
      }
    });
    _notify();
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
            'Select all that apply. This helps us personalise your care.',
            style: MatCareTheme.bodySecondary,
          ),
          const SizedBox(height: 24),

          // Chips Wrap
          Wrap(
            spacing: 10,
            runSpacing: 12,
            children: _availableConditions.map((cond) {
              final isSelected = _selected.contains(cond);
              return MatCareChip(
                label: cond.display,
                selected: isSelected,
                onTap: () => _toggleCondition(cond),
              );
            }).toList(),
          ),

          const SizedBox(height: 32),

          // Other (Optional) input
          FormInput(
            label: 'Other (Optional)',
            hint: 'Describe any other condition',
            controller: _otherController,
            onChanged: (_) => _notify(),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
