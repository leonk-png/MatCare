import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 4 of 8 — Height measurement.
class HeightStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const HeightStep({super.key, required this.profile, required this.onChanged});

  @override
  State<HeightStep> createState() => _HeightStepState();
}

class _HeightStepState extends State<HeightStep> {
  late bool _isFeet;
  late TextEditingController _cmController;
  late TextEditingController _feetController;
  late TextEditingController _inchesController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _isFeet = widget.profile.preferHeightInFeet;
    final initialCm = widget.profile.heightCm;

    if (initialCm != null) {
      _cmController = TextEditingController(text: initialCm.toStringAsFixed(0));
      final totalInches = (initialCm / 2.54).round();
      final ft = totalInches ~/ 12;
      final inch = totalInches % 12;
      _feetController = TextEditingController(text: ft.toString());
      _inchesController = TextEditingController(text: inch.toString());
    } else {
      _cmController = TextEditingController();
      _feetController = TextEditingController();
      _inchesController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _cmController.dispose();
    _feetController.dispose();
    _inchesController.dispose();
    super.dispose();
  }

  void _onUnitToggle(int index) {
    final nextIsFeet = index == 1;
    if (nextIsFeet == _isFeet) return;

    setState(() {
      _isFeet = nextIsFeet;
      _errorText = null;
      if (_isFeet) {
        final cm = double.tryParse(_cmController.text.trim());
        if (cm != null && cm > 0) {
          final totalInches = (cm / 2.54).round();
          final ft = totalInches ~/ 12;
          final inch = totalInches % 12;
          _feetController.text = ft.toString();
          _inchesController.text = inch.toString();
        }
      } else {
        final ft = int.tryParse(_feetController.text.trim()) ?? 0;
        final inch = double.tryParse(_inchesController.text.trim()) ?? 0;
        if (ft > 0 || inch > 0) {
          final totalInches = (ft * 12) + inch;
          final cm = (totalInches * 2.54).round();
          _cmController.text = cm.toString();
        }
      }
    });
    _notify();
  }

  void _notify() {
    double? calculatedCm;
    String? err;

    if (_isFeet) {
      final ftText = _feetController.text.trim();
      final inText = _inchesController.text.trim();
      if (ftText.isNotEmpty || inText.isNotEmpty) {
        final ft = int.tryParse(ftText) ?? 0;
        final inch = double.tryParse(inText) ?? 0;
        if (ft < 2 || ft > 8 || inch < 0 || inch >= 12) {
          err = 'Please enter a realistic height';
        } else {
          final totalInches = (ft * 12) + inch;
          calculatedCm = totalInches * 2.54;
          if (calculatedCm < 60 || calculatedCm > 260) {
            err = 'Please enter a realistic height';
          }
        }
      }
    } else {
      final text = _cmController.text.trim();
      if (text.isNotEmpty) {
        final val = double.tryParse(text);
        if (val == null || val < 60 || val > 260) {
          err = 'Please enter a valid height between 60 and 260 cm';
        } else {
          calculatedCm = val;
        }
      }
    }

    setState(() {
      _errorText = err;
    });

    final updated = widget.profile.copyWith(
      heightCm: err == null ? calculatedCm : null,
      preferHeightInFeet: _isFeet,
      heightProvenance: (err == null && calculatedCm != null)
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
            'This helps us calibrate accurate health tracking throughout your pregnancy.',
            style: MatCareTheme.bodySecondary,
          ),
          const SizedBox(height: 24),

          // Unit switch
          SegmentedUnitSelector(
            options: const ['cm', 'ft/in'],
            selectedIndex: _isFeet ? 1 : 0,
            onChanged: _onUnitToggle,
          ),

          const SizedBox(height: 28),

          if (!_isFeet) ...[
            FormInput(
              label: 'Height (cm)',
              hint: 'e.g. 165',
              controller: _cmController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}')),
              ],
              onChanged: (_) => _notify(),
            ),
          ] else ...[
            Text('HEIGHT', style: MatCareTheme.fieldLabel),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _feetController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: MatCareTheme.inputText.copyWith(
                      color: MatCareTheme.textColor(context),
                    ),
                    decoration: MatCareTheme.inputDecoration(
                      context: context,
                      hint: 'Feet',
                      suffix: Padding(
                        padding: const EdgeInsets.only(right: 12.0),
                        child: Text('ft', style: MatCareTheme.captionText),
                      ),
                    ),
                    onChanged: (_) => _notify(),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: TextFormField(
                    controller: _inchesController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,1}'),
                      ),
                    ],
                    style: MatCareTheme.inputText.copyWith(
                      color: MatCareTheme.textColor(context),
                    ),
                    decoration: MatCareTheme.inputDecoration(
                      context: context,
                      hint: 'Inches',
                      suffix: Padding(
                        padding: const EdgeInsets.only(right: 12.0),
                        child: Text('in', style: MatCareTheme.captionText),
                      ),
                    ),
                    onChanged: (_) => _notify(),
                  ),
                ),
              ],
            ),
          ],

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
