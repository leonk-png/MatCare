import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/maternal_health_data.dart';
import '../repositories/doctor_contacts_repository.dart';
import '../services/worker_api_client.dart';

class DoctorContactsScreen extends StatefulWidget {
  const DoctorContactsScreen({
    super.key,
    required this.repository,
    this.accountAvailable = true,
  });

  final DoctorContactsRepository? repository;
  final bool accountAvailable;

  @override
  State<DoctorContactsScreen> createState() => _DoctorContactsScreenState();
}

class _DoctorContactsScreenState extends State<DoctorContactsScreen> {
  List<DoctorContact> _contacts = const [];
  bool _loading = true;
  String? _loadError;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final repository = widget.repository;
    if (!widget.accountAvailable || repository == null) {
      if (mounted) {
        setState(() {
          _contacts = const [];
          _loading = false;
          _loadError = null;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final contacts = await repository.list();
      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = _friendlyError(error, loading: true);
      });
    }
  }

  Future<void> _addContact() => _editContact();

  Future<void> _editContact([DoctorContact? contact]) async {
    final repository = widget.repository;
    if (!widget.accountAvailable || repository == null) {
      setState(
        () => _actionError = 'Sign in and connect to MatCare to save doctor contacts to your account.',
      );
      return;
    }
    final saved = await showModalBottomSheet<DoctorContact>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DoctorContactForm(
        initial: contact,
        onSave: (value) => value.id == null
            ? repository.create(value)
            : repository.update(value),
      ),
    );
    if (saved == null || !mounted) return;
    await _loadContacts();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          contact == null ? 'Doctor contact saved.' : 'Doctor contact updated.',
        ),
      ),
    );
  }

  Future<void> _setPrimary(DoctorContact contact) async {
    final repository = widget.repository;
    if (repository == null || contact.id == null) return;
    try {
      await repository.setPrimary(contact.id!);
      await _loadContacts();
      if (mounted) setState(() => _actionError = null);
    } catch (error) {
      if (mounted) setState(() => _actionError = _friendlyError(error));
    }
  }

  Future<void> _deleteContact(DoctorContact contact) async {
    final id = contact.id;
    final repository = widget.repository;
    if (id == null || repository == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete doctor contact?'),
        content: Text('Remove ${contact.name} from your saved contacts?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.delete(id);
      await _loadContacts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Doctor contact deleted.')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _actionError = _friendlyError(error));
    }
  }

  Future<void> _launch(Uri uri, String action) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          mounted) {
        setState(() => _actionError = 'No app is available to $action.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _actionError = 'Could not $action. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('My Doctor Contacts')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addContact,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add doctor'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !widget.accountAvailable || widget.repository == null
          ? _accountRequired(colors)
          : _loadError != null
          ? _errorState(colors)
          : _contacts.isEmpty
          ? _emptyState(colors)
          : RefreshIndicator(
              onRefresh: _loadContacts,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  if (_actionError != null) ...[
                    _messageCard(_actionError!, colors.error),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Your contacts are saved to your account and available after you sign in again.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  for (final contact in _contacts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _contactCard(contact, colors),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _contactCard(DoctorContact contact, ColorScheme colors) {
    final phone = contact.phone.trim();
    final address = contact.location?.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.medical_services_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contact.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (contact.isPrimary)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Chip(
                            avatar: const Icon(Icons.star_rounded, size: 16),
                            label: const Text('Preferred doctor'),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      if (contact.specialization?.isNotEmpty == true)
                        Text(
                          contact.specialization!,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      if (contact.clinicName?.isNotEmpty == true)
                        Text(
                          contact.clinicName!,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Manage contact',
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        _editContact(contact);
                      case 'primary':
                        _setPrimary(contact);
                      case 'delete':
                        _deleteContact(contact);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (!contact.isPrimary)
                      const PopupMenuItem(
                        value: 'primary',
                        child: Text('Set as preferred'),
                      ),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () =>
                  _launch(Uri(scheme: 'tel', path: phone), 'call this number'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    const Icon(Icons.phone_outlined, size: 19),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        phone,
                        style: TextStyle(color: colors.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (contact.email?.isNotEmpty == true)
              InkWell(
                onTap: () => _launch(
                  Uri(scheme: 'mailto', path: contact.email),
                  'send email',
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.email_outlined, size: 19),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          contact.email!,
                          style: TextStyle(color: colors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (address?.isNotEmpty == true)
              InkWell(
                onTap: () => _launch(
                  Uri.https('www.google.com', '/maps/search/', {
                    'api': '1',
                    'query': address,
                  }),
                  'open the location',
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 19),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          address!,
                          style: TextStyle(color: colors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (contact.notes?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(
                contact.notes!,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _accountRequired(ColorScheme colors) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_outlined, size: 48, color: colors.primary),
          const SizedBox(height: 14),
          Text(
            'Sign in to save contacts',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Doctor contacts are stored securely with your account so they stay available on your devices. Connect and sign in before adding a contact.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          if (_actionError != null) ...[
            const SizedBox(height: 12),
            Text(
              _actionError!,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.error),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _emptyState(ColorScheme colors) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.medical_services_outlined,
            size: 52,
            color: colors.primary,
          ),
          const SizedBox(height: 14),
          Text(
            'No doctor contacts yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Add a doctor using just their name and phone number. Clinic and other details are optional.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _addContact,
            icon: const Icon(Icons.add),
            label: const Text('Add doctor'),
          ),
        ],
      ),
    ),
  );

  Widget _errorState(ColorScheme colors) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_outlined, size: 44, color: colors.error),
          const SizedBox(height: 12),
          Text(_loadError!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loadContacts,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    ),
  );

  Widget _messageCard(String message, Color color) => Card(
    color: color.withValues(alpha: .10),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(message, style: TextStyle(color: color)),
    ),
  );
}

class _DoctorContactForm extends StatefulWidget {
  const _DoctorContactForm({this.initial, required this.onSave});

  final DoctorContact? initial;
  final Future<DoctorContact> Function(DoctorContact contact) onSave;

  @override
  State<_DoctorContactForm> createState() => _DoctorContactFormState();
}

class _DoctorContactFormState extends State<_DoctorContactForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _clinic;
  late final TextEditingController _email;
  late final TextEditingController _specialization;
  late final TextEditingController _location;
  late final TextEditingController _notes;
  bool _saving = false;
  bool _importing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final contact = widget.initial;
    _name = TextEditingController(text: contact?.name ?? '');
    _phone = TextEditingController(text: contact?.phone ?? '');
    _clinic = TextEditingController(text: contact?.clinicName ?? '');
    _email = TextEditingController(text: contact?.email ?? '');
    _specialization = TextEditingController(
      text: contact?.specialization ?? '',
    );
    _location = TextEditingController(text: contact?.location ?? '');
    _notes = TextEditingController(text: contact?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _clinic.dispose();
    _email.dispose();
    _specialization.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _importContact() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      setState(
        () => _error = 'Contact import is available on Android and iPhone. You can enter the details below.',
      );
      return;
    }
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final permission = await FlutterContacts.permissions.request(
        PermissionType.read,
      );
      if (permission != PermissionStatus.granted &&
          permission != PermissionStatus.limited) {
        setState(
          () => _error = permission == PermissionStatus.permanentlyDenied
              ? 'Contact access is off. Allow it in device settings, or enter the details manually.'
              : 'Contact access was not allowed. You can enter the details manually.',
        );
        return;
      }
      final selected = await FlutterContacts.native.showPicker(
        properties: const {ContactProperty.phone},
      );
      if (selected == null) return;
      if (selected.phones.isEmpty) {
        setState(
          () => _error =
              'That contact has no phone number. Enter the details manually.',
        );
        return;
      }
      setState(() {
        _name.text = selected.displayName?.trim().isNotEmpty == true
            ? selected.displayName!.trim()
            : _name.text;
        _phone.text = selected.phones.first.number;
      });
    } on PlatformException {
      setState(
        () => _error = 'Could not open device contacts. Enter the details manually or try again.',
      );
    } catch (_) {
      setState(
        () => _error = 'Could not import this contact. Enter the details manually or try again.',
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  String? _optional(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.initial;
    final contact = DoctorContact(
      id: existing?.id,
      name: _name.text.trim(),
      phone: _normalizePhone(_phone.text),
      clinicName: _optional(_clinic),
      email: _optional(_email),
      specialization: _optional(_specialization),
      location: _optional(_location),
      notes: _optional(_notes),
      isPrimary: existing?.isPrimary ?? false,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await widget.onSave(contact);
      if (mounted) Navigator.of(context).pop(saved);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = _friendlyError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final editing = widget.initial != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  editing ? 'Edit doctor contact' : 'Add doctor contact',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Name and phone are required. Everything else is optional.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _saving || _importing ? null : _importContact,
                  icon: _importing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.contacts_outlined),
                  label: const Text('Choose from contacts'),
                ),
                const SizedBox(height: 12),
                _field(
                  _name,
                  label: "Doctor's full name",
                  required: true,
                  capitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                _field(
                  _phone,
                  label: 'Phone number',
                  required: true,
                  keyboardType: TextInputType.phone,
                  hint: '+254 712 345 678',
                  helper: 'Include the country code, for example +254.',
                  validator: (value) {
                    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                    return digits.length < 7 || digits.length > 15
                        ? 'Enter a valid phone number with country code.'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                _field(
                  _clinic,
                  label: 'Hospital or clinic (optional)',
                  capitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                _field(
                  _email,
                  label: 'Email address (optional)',
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) =>
                      value == null ||
                          value.trim().isEmpty ||
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(value.trim())
                      ? null
                      : 'Enter a valid email address.',
                ),
                const SizedBox(height: 12),
                _field(_specialization, label: 'Specialization (optional)'),
                const SizedBox(height: 12),
                _field(_location, label: 'Hospital location (optional)'),
                const SizedBox(height: 12),
                _field(
                  _notes,
                  label: 'Additional notes (optional)',
                  maxLines: 3,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: TextStyle(color: colors.error),
                    key: const Key('doctor-contact-form-error'),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _submit,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(_saving ? 'Saving…' : 'Save contact'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller, {
    required String label,
    bool required = false,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
    String? hint,
    String? helper,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    textCapitalization: capitalization,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      border: const OutlineInputBorder(),
    ),
    validator:
        validator ??
        (required
            ? (value) => value == null || value.trim().isEmpty
                  ? 'This field is required.'
                  : null
            : null),
  );
}

String _normalizePhone(String value) =>
    value.trim().replaceAll(RegExp(r'[\s().-]'), '');

String _friendlyError(Object error, {bool loading = false}) {
  if (error is WorkerApiException) {
    if (error.statusCode == 409) {
      return 'This phone number is already saved. Open the existing contact to edit it.';
    }
    if (error.statusCode == 401) {
      return 'Your sign-in expired. Sign in again, then retry.';
    }
    if (error.statusCode == 0) {
      return 'The request timed out. Check your connection and retry.';
    }
    if (error.statusCode >= 500) {
      return 'Doctor contacts are temporarily unavailable. Your entries were not changed; retry when the connection returns.';
    }
    return error.message;
  }
  return loading
      ? 'Could not load doctor contacts. Check your connection and retry.'
      : 'Could not save the contact. Your entered details are still here; retry when the connection returns.';
}
