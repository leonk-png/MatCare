import 'package:flutter/material.dart';

import '../services/health_summary_share_service.dart';
import '../services/worker_api_client.dart';
import '../theme/app_theme.dart';

class HealthSummaryShareScreen extends StatefulWidget {
  const HealthSummaryShareScreen({super.key, required this.token});
  final String token;

  @override
  State<HealthSummaryShareScreen> createState() =>
      _HealthSummaryShareScreenState();
}

class _HealthSummaryShareScreenState extends State<HealthSummaryShareScreen> {
  Map<String, dynamic>? _summary;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await HealthSummaryShareService().loadPublicSummary(
        widget.token,
      );
      if (!mounted) return;
      setState(() {
        _summary = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is WorkerApiException && error.statusCode == 410
            ? 'This link has expired or the patient has revoked access.'
            : error is WorkerApiException && error.statusCode == 404
            ? 'This health summary link is invalid.'
            : 'The health summary could not be loaded. Check your connection and retry.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MatCareTheme.pageColor(context),
    appBar: AppBar(title: const Text('MatCare Health Summary')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: _loading
            ? const CircularProgressIndicator(color: MatCareTheme.primaryPink)
            : _error != null
            ? Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
            : _buildSummary(context),
      ),
    ),
  );

  Widget _buildSummary(BuildContext context) {
    final data = _summary!;
    final updated = DateTime.tryParse(data['updatedAt'] as String? ?? '');
    final contact = data['emergencyContact'] as Map<String, dynamic>?;
    final allergies =
        (data['allergies'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    final conditions =
        (data['medicalHistory'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['patientName'] as String? ?? 'Name not recorded',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Updated ${updated == null ? 'recently' : '${updated.toLocal()}'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Divider(height: 28),
                _field('Pregnancy status', _display(data['pregnancyStatus'])),
                _field(
                  'Pregnancy week',
                  data['pregnancyWeek'] == null
                      ? null
                      : 'Week ${data['pregnancyWeek']}',
                ),
                _field(
                  'Expected delivery date',
                  _display(data['expectedDeliveryDate']),
                ),
                _field(
                  'Last menstrual period',
                  _display(data['lastMenstrualPeriod']),
                ),
                _field('Blood group', _display(data['bloodType'])),
                _field(
                  'Allergies',
                  allergies.isEmpty ? null : allergies.join(', '),
                ),
                _field(
                  'Medical history',
                  conditions.isEmpty ? null : conditions.join(', '),
                ),
                _field(
                  'Emergency contact',
                  contact == null
                      ? null
                      : [
                              contact['name'],
                              contact['relationship'],
                              contact['phone'],
                            ]
                            .where(
                              (part) =>
                                  part != null && part.toString().isNotEmpty,
                            )
                            .join(' · '),
                ),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'This is a patient shared summary and is not a substitute for clinical assessment.',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  String _display(Object? value) => value == null || value.toString().isEmpty
      ? 'Not recorded or not shared'
      : value.toString();

  Widget _field(String label, String? value) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(
          value == null || value.isEmpty ? 'Not recorded or not shared' : value,
        ),
      ],
    ),
  );
}
