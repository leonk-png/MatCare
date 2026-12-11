import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../theme/app_theme.dart';
import '../../models/maternal_profile.dart';
import '../../widgets/matcare_widgets.dart';

/// Step 1 of 8 — Pregnancy Timeline.
/// Supports three calculation modes: Due Date, Pregnancy Week, and LMP.
class PregnancyTimelineStep extends StatefulWidget {
  final MaternalProfile profile;
  final ValueChanged<MaternalProfile> onChanged;

  const PregnancyTimelineStep({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  @override
  State<PregnancyTimelineStep> createState() => _PregnancyTimelineStepState();
}

class _PregnancyTimelineStepState extends State<PregnancyTimelineStep> {
  late PregnancyDateMethod _mode;
  late TextEditingController _dueDateController;
  late TextEditingController _weekController;
  late TextEditingController _lmpController;
  DateTime? _selectedDueDate;
  DateTime? _selectedLmp;
  String? _dueDateError;
  String? _weekError;

  final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _mode = widget.profile.pregnancyDateMethod ?? PregnancyDateMethod.dueDate;
    _selectedDueDate = widget.profile.dueDate;
    _selectedLmp = widget.profile.lastMenstrualPeriod;
    _dueDateController = TextEditingController(
      text: _selectedDueDate != null
          ? _dateFormat.format(_selectedDueDate!)
          : '',
    );
    _weekController = TextEditingController(
      text: widget.profile.pregnancyWeekNumber?.toString() ?? '',
    );
    _lmpController = TextEditingController(
      text: _selectedLmp != null ? _dateFormat.format(_selectedLmp!) : '',
    );
  }

  @override
  void dispose() {
    _dueDateController.dispose();
    _weekController.dispose();
    _lmpController.dispose();
    super.dispose();
  }

  void _notify() {
    MaternalProfile updated;
    switch (_mode) {
      case PregnancyDateMethod.dueDate:
        updated = widget.profile.copyWith(
          pregnancyDateMethod: _mode,
          dueDate: _selectedDueDate,
          pregnancyTimelineProvenance: _selectedDueDate != null
              ? DataProvenance.provided
              : DataProvenance.skipped,
        );
      case PregnancyDateMethod.week:
        final w = int.tryParse(_weekController.text.trim());
        updated = widget.profile.copyWith(
          pregnancyDateMethod: _mode,
          pregnancyWeekNumber: w,
          pregnancyTimelineProvenance: w != null
              ? DataProvenance.provided
              : DataProvenance.skipped,
        );
      case PregnancyDateMethod.lmp:
        updated = widget.profile.copyWith(
          pregnancyDateMethod: _mode,
          lastMenstrualPeriod: _selectedLmp,
          // Calculate estimated due date: LMP + 280 days.
          dueDate: _selectedLmp?.add(const Duration(days: 280)),
          pregnancyTimelineProvenance: _selectedLmp != null
              ? DataProvenance.provided
              : DataProvenance.skipped,
        );
    }
    widget.onChanged(updated);
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate ?? now.add(const Duration(days: 180)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 300)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: MatCareTheme.primaryPink,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedDueDate = picked;
        _dueDateController.text = _dateFormat.format(picked);
        _dueDateError = null;
      });
      _notify();
    }
  }

  Future<void> _pickLmp() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedLmp ?? now.subtract(const Duration(days: 70)),
      firstDate: now.subtract(const Duration(days: 300)),
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: MatCareTheme.primaryPink,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedLmp = picked;
        _lmpController.text = _dateFormat.format(picked);
      });
      _notify();
    }
  }

  void _validateWeek(String value) {
    final w = int.tryParse(value.trim());
    setState(() {
      if (value.isEmpty) {
        _weekError = null;
      } else if (w == null) {
        _weekError = 'Enter a whole number';
      } else if (w < 1 || w > 42) {
        _weekError = 'Week must be between 1 and 42';
      } else {
        _weekError = null;
      }
    });
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mode chips.
        Wrap(
          spacing: 10,
          children: [
            MatCareChip(
              label: 'Due date',
              selected: _mode == PregnancyDateMethod.dueDate,
              onTap: () {
                setState(() => _mode = PregnancyDateMethod.dueDate);
                _notify();
              },
            ),
            MatCareChip(
              label: 'Week',
              selected: _mode == PregnancyDateMethod.week,
              onTap: () {
                setState(() => _mode = PregnancyDateMethod.week);
                _notify();
              },
            ),
            MatCareChip(
              label: 'LMP',
              selected: _mode == PregnancyDateMethod.lmp,
              onTap: () {
                setState(() => _mode = PregnancyDateMethod.lmp);
                _notify();
              },
            ),
          ],
        ),
        const SizedBox(height: 28),

        // Mode-specific input.
        if (_mode == PregnancyDateMethod.dueDate) ...[
          Text('EXPECTED DELIVERY DATE', style: MatCareTheme.fieldLabel),
          const SizedBox(height: 8),
          TextFormField(
            controller: _dueDateController,
            readOnly: true,
            onTap: _pickDueDate,
            style: MatCareTheme.inputText.copyWith(
              color: MatCareTheme.textColor(context),
            ),
            decoration: MatCareTheme.inputDecoration(
              context: context,
              hint: 'dd/mm/yyyy',
              suffix: GestureDetector(
                onTap: _pickDueDate,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: MatCareTheme.mutedColor(context),
                  ),
                ),
              ),
            ),
          ),
          if (_dueDateError != null) ...[
            const SizedBox(height: 6),
            Text(
              _dueDateError!,
              style: TextStyle(
                color: MatCareTheme.errorColor(context),
                fontSize: 12,
              ),
            ),
          ],
        ],

        if (_mode == PregnancyDateMethod.week) ...[
          Text('CURRENT PREGNANCY WEEK', style: MatCareTheme.fieldLabel),
          const SizedBox(height: 8),
          TextFormField(
            controller: _weekController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: MatCareTheme.inputText.copyWith(
              color: MatCareTheme.textColor(context),
            ),
            decoration: MatCareTheme.inputDecoration(
              context: context,
              hint: 'e.g. 20',
            ),
            onChanged: _validateWeek,
          ),
          if (_weekError != null) ...[
            const SizedBox(height: 6),
            Text(
              _weekError!,
              style: TextStyle(
                color: MatCareTheme.errorColor(context),
                fontSize: 12,
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Enter a number between 1 and 42.',
              style: MatCareTheme.bodyText.copyWith(fontSize: 12),
            ),
          ],
        ],

        if (_mode == PregnancyDateMethod.lmp) ...[
          Text('FIRST DAY OF LAST PERIOD', style: MatCareTheme.fieldLabel),
          const SizedBox(height: 8),
          TextFormField(
            controller: _lmpController,
            readOnly: true,
            onTap: _pickLmp,
            style: MatCareTheme.inputText.copyWith(
              color: MatCareTheme.textColor(context),
            ),
            decoration: MatCareTheme.inputDecoration(
              context: context,
              hint: 'dd/mm/yyyy',
              suffix: GestureDetector(
                onTap: _pickLmp,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: MatCareTheme.mutedColor(context),
                  ),
                ),
              ),
            ),
          ),
          if (_selectedLmp != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MatCareTheme.inputSurface,
                borderRadius: MatCareTheme.tileRadius,
                border: Border.all(color: MatCareTheme.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: MatCareTheme.blushPink,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Estimated due date: '
                      '${_dateFormat.format(_selectedLmp!.add(const Duration(days: 280)))} (estimate)',
                      style: MatCareTheme.bodyText.copyWith(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}
