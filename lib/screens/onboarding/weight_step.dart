import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 5 of 8 — Pre-pregnancy weight measurement.
class WeightStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const WeightStep({super.key, required this.profile, required this.onChanged});

  @override
  State<WeightStep> createState() => _WeightStepState();
}

class _WeightStepState extends State<WeightStep> {
  late bool _isLbs;
  late TextEditingController _weightController;
  String? _errorText;

  static const double _lbToKg = 0.45359237;

  @override
  void initState() {
    super.initState();
    _isLbs = widget.profile.preferWeightInLbs;
    final initialKg = widget.profile.prePregnancyWeightKg;

    if (initialKg != null) {
      if (_isLbs) {
        final lbs = initialKg / _lbToKg;
        _weightController = TextEditingController(text: lbs.toStringAsFixed(1));
      } else {
        _weightController = TextEditingController(
          text: initialKg.toStringAsFixed(1),
        );
      }
    } else {
      _weightController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  void _onUnitToggle(int index) {
    final nextIsLbs = index == 1;
    if (nextIsLbs == _isLbs) return;

    setState(() {
      _isLbs = nextIsLbs;
      _errorText = null;
      final currentVal = double.tryParse(_weightController.text.trim());
      if (currentVal != null && currentVal > 0) {
        if (_isLbs) {
          // kg -> lbs
          final lbs = currentVal / _lbToKg;
          _weightController.text = lbs.toStringAsFixed(1);
        } else {
          // lbs -> kg
          final kg = currentVal * _lbToKg;
          _weightController.text = kg.toStringAsFixed(1);
        }
      }
    });
    _notify();
  }

  void _notify() {
    final text = _weightController.text.trim();
    double? calculatedKg;
    String? err;

    if (text.isNotEmpty) {
      final val = double.tryParse(text);
      if (val == null) {
        err = 'Please enter a valid numeric weight';
      } else if (_isLbs) {
        if (val < 60 || val > 650) {
          err = 'Please enter a realistic weight between 60 and 650 lbs';
        } else {
          calculatedKg = val * _lbToKg;
        }
      } else {
        if (val < 30 || val > 300) {
          err = 'Please enter a realistic weight between 30 and 300 kg';
        } else {
          calculatedKg = val;
        }
      }
    }

    setState(() {
      _errorText = err;
    });

    final updated = widget.profile.copyWith(
      prePregnancyWeightKg: err == null ? calculatedKg : null,
      preferWeightInLbs: _isLbs,
      weightProvenance: (err == null && calculatedKg != null)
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
            'Your pre-pregnancy weight helps us monitor healthy maternal weight gain throughout your trimesters.',
            style: MatCareTheme.bodySecondary,
          ),
          const SizedBox(height: 24),

          // Unit selector
          SegmentedUnitSelector(
            options: const ['kg', 'lb'],
            selectedIndex: _isLbs ? 1 : 0,
            onChanged: _onUnitToggle,
          ),

          const SizedBox(height: 28),

          FormInput(
            label: _isLbs
                ? 'Pre-pregnancy weight (lb)'
                : 'Pre-pregnancy weight (kg)',
            hint: _isLbs ? 'e.g. 150' : 'e.g. 68',
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}')),
            ],
            onChanged: (_) => _notify(),
          ),

          if (_errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorText!,
              style: TextStyle(
                color: MatCareTheme.errorColor(context),
                fontSize: 13,
              ),
            ),
          ],

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
