import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/maternal_profile.dart';
import '../services/health_summary_share_service.dart';
import '../theme/app_theme.dart';
import 'matcare_widgets.dart';

class HealthSummaryShareModal extends StatefulWidget {
  const HealthSummaryShareModal({super.key, required this.profile});
  final MaternalProfile profile;

  @override
  State<HealthSummaryShareModal> createState() => _HealthSummaryModalState();
}

class _HealthSummaryModalState extends State<HealthSummaryShareModal> {
  String? _url;
  bool _medical = true;
  bool _emergency = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _restoreLink();
  }

  Future<void> _restoreLink() async {
    try {
      final share = await HealthSummaryShareService().existingShare();
      if (mounted && share != null) {
        setState(() {
          _url = share['url'] as String;
          _medical = share['shareMedical'] as bool;
          _emergency = share['shareEmergencyContact'] as bool;
        });
      }
    } catch (_) {}
  }

  Future<void> _createLink() async {
    setState(() => _busy = true);
    try {
      final url = await HealthSummaryShareService().createShare(
        shareMedical: _medical,
        shareEmergencyContact: _emergency,
      );
      if (mounted) setState(() => _url = url);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revoke() async {
    try {
      await HealthSummaryShareService().revokeAllShares();
      if (mounted) setState(() => _url = null);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _changePermission({bool? medical, bool? emergency}) async {
    if (_url != null) {
      try {
        await HealthSummaryShareService().revokeAllShares();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not revoke the previous share: $error'),
            ),
          );
        }
        return;
      }
    }
    if (mounted) {
      setState(() {
        if (medical != null) _medical = medical;
        if (emergency != null) _emergency = emergency;
        _url = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'My health summary',
            style: MatCareTheme.headlineWhite(fontSize: 20)
                .copyWith(color: MatCareTheme.textColor(context)),
          ),
          const SizedBox(height: 8),
          Text(
            'The QR contains a secure link, not your medical details. Your name is always shown. Pregnancy details and health information are shared only when “Share medical details” is on. Access expires after 30 days; you can revoke it anytime.',
            textAlign: TextAlign.center,
            style: MatCareTheme.captionText.copyWith(
              color: MatCareTheme.mutedColor(context),
            ),
          ),
          const SizedBox(height: 20),
          if (_url == null)
            const SizedBox.square(
              dimension: 180,
              child: Icon(Icons.qr_code_2, size: 90),
            )
          else
            GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: QrImageView(
                      data: _url!,
                      version: QrVersions.auto,
                      size: 300,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Colors.black,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ),
              child: QrImageView(
                data: _url!,
                version: QrVersions.auto,
                size: 180,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            widget.profile.userName?.trim().isNotEmpty == true
                ? widget.profile.userName!.trim()
                : 'Name not added',
            style: MatCareTheme.bodyText.copyWith(fontWeight: FontWeight.w700),
          ),
          SwitchListTile(
            title: const Text('Share medical details'),
            subtitle: const Text(
              'Pregnancy status, dates, blood type, allergies and medical history',
            ),
            value: _medical,
            onChanged: (v) => _changePermission(medical: v),
          ),
          SwitchListTile(
            title: const Text('Share emergency contact'),
            value: _emergency,
            onChanged: (v) => _changePermission(emergency: v),
          ),
          PrimaryButton(
            label: _busy
                ? 'Creating secure QRâ€¦'
                : (_url == null ? 'Create secure QR code' : 'Refresh QR code'),
            loading: _busy,
            onTap: _busy ? null : _createLink,
          ),
          if (_url != null) ...[
            TextButton.icon(
              onPressed: () => Printing.layoutPdf(
                onLayout: (_) async {
                  final document = pw.Document();
                  document.addPage(
                    pw.Page(
                      build: (context) => pw.Center(
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                            pw.Text(
                              'MatCare Secure Health Summary',
                              style: pw.TextStyle(fontSize: 20),
                            ),
                            pw.SizedBox(height: 24),
                            pw.BarcodeWidget(
                              barcode: pw.Barcode.qrCode(),
                              data: _url!,
                              width: 220,
                              height: 220,
                            ),
                            pw.SizedBox(height: 16),
                            pw.Text(
                              'This QR grants time limited access to the health summary.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                  return document.save();
                },
              ),
              icon: const Icon(Icons.print),
              label: const Text('Print or save QR'),
            ),
            TextButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: _url!));
                if (mounted) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Secure summary link copied.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy secure link'),
            ),
            TextButton.icon(
              onPressed: _revoke,
              icon: const Icon(Icons.link_off),
              label: const Text('Revoke all QR links'),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  );
}
