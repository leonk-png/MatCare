import 'package:flutter/material.dart';

import '../../services/auth_notifier.dart';
import '../../services/clerk_auth_service.dart';
import '../../services/matcare_notification_service.dart';
import '../../services/partner_role_controller.dart';
import '../../services/partner_service.dart';
import '../../services/secure_local_preferences.dart';
import '../../services/worker_api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

/// Dedicated Partner Sign In screen.
class PartnerSignInScreen extends StatefulWidget {
  const PartnerSignInScreen({
    super.key,
    this.authService,
    this.partnerService,
  });

  final ClerkAuthService? authService;
  final PartnerService? partnerService;

  @override
  State<PartnerSignInScreen> createState() => _PartnerSignInScreenState();
}

class _PartnerSignInScreenState extends State<PartnerSignInScreen> {
  static const _prefRememberKey = 'matcare_partner_remember_me';
  static const _prefIdentifierKey = 'matcare_partner_saved_identifier';

  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _verificationCodeController = TextEditingController();

  late final ClerkAuthService _auth = widget.authService ?? ClerkAuthService();
  late final PartnerService _partnerService =
      widget.partnerService ?? PartnerService();

  bool _rememberMe = true;
  bool _passwordVisible = false;
  bool _busy = false;
  bool _verificationPending = false;
  String? _verificationIdentifier;
  String? _error;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    _loadRememberedIdentifier();
  }

  Future<void> _loadRememberedIdentifier() async {
    try {
      final prefs = await SecureLocalPreferences.getInstance();
      final remember = await prefs.getBool(_prefRememberKey);
      final saved = await prefs.getString(_prefIdentifierKey);
      if (!mounted) return;
      setState(() {
        _rememberMe = remember ?? true;
        if (_rememberMe && saved != null && saved.isNotEmpty) {
          _identifierController.text = saved;
        }
      });
    } catch (_) {}
  }

  Future<void> _persistRememberMe() async {
    try {
      final prefs = await SecureLocalPreferences.getInstance();
      await prefs.setBool(_prefRememberKey, _rememberMe);
      if (_rememberMe) {
        await prefs.setString(
          _prefIdentifierKey,
          _identifierController.text.trim(),
        );
      } else {
        await prefs.remove(_prefIdentifierKey);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _verificationCodeController.dispose();
    super.dispose();
  }

  Future<void> _finishPartnerSignIn() async {
    await _persistRememberMe();
    await AuthNotifier.instance.refresh();
    await matCareRoleController.setRole('partner');
    if (WorkerApiClient.canUseRemoteApi) {
      try {
        await _partnerService.updateRole('partner');
      } catch (_) {}
    }
    try {
      await MatCareNotificationService.instance.syncDeviceToken();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil('/partner-dashboard', (_) => false);
  }

  Future<void> _signIn() async {
    if (_busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _busy = true;
      _error = null;
      _infoMessage = null;
    });

    try {
      await _auth.signIn(
        email: _identifierController.text.trim(),
        password: _passwordController.text,
      );
      final current = await _auth.currentUser();
      if (!mounted) return;
      if (current == null) {
        throw StateError('Could not restore the signed-in session.');
      }
      await _finishPartnerSignIn();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error is ClerkSignInVerificationPending) {
          _verificationPending = true;
          _verificationIdentifier =
              error.safeIdentifier ?? _identifierController.text.trim();
        } else {
          final raw = error
              .toString()
              .replaceFirst('Exception: ', '')
              .replaceFirst('StateError: ', '')
              .trim();
          _error = raw.isEmpty
              ? 'Incorrect credentials. Please try again.'
              : raw;
        }
      });
    }
  }

  Future<void> _verifySignIn() async {
    final code = _verificationCodeController.text.trim();
    if (code.isEmpty || _busy) {
      setState(() => _error = 'Enter the verification code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.verifySignIn(code);
      await _finishPartnerSignIn();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.toString().replaceFirst('Exception: ', '').trim();
      });
    }
  }

  Future<void> _openForgotPasswordDialog() async {
    final emailCtrl = TextEditingController(
      text: _identifierController.text.contains('@')
          ? _identifierController.text.trim()
          : '',
    );
    final codeCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    var codeSent = false;
    var dialogBusy = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(codeSent ? 'Reset Password' : 'Forgot Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dialogError != null) ...[
                Text(
                  dialogError!,
                  style: TextStyle(
                    color: MatCareTheme.emergencyButton,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (!codeSent)
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                )
              else ...[
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reset Code',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password (min 8 chars)',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: dialogBusy ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: dialogBusy
                  ? null
                  : () async {
                      setDialogState(() {
                        dialogBusy = true;
                        dialogError = null;
                      });
                      try {
                        if (!codeSent) {
                          await _auth.requestPasswordReset(
                            emailCtrl.text.trim(),
                          );
                          setDialogState(() {
                            codeSent = true;
                            dialogBusy = false;
                          });
                        } else {
                          await _auth.completePasswordReset(
                            code: codeCtrl.text.trim(),
                            newPassword: newPassCtrl.text,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            setState(() {
                              _infoMessage =
                                  'Password updated. You can now sign in.';
                            });
                          }
                        }
                      } catch (e) {
                        setDialogState(() {
                          dialogBusy = false;
                          dialogError = e.toString();
                        });
                      }
                    },
              child: Text(codeSent ? 'Update Password' : 'Send Reset Code'),
            ),
          ],
        ),
      ),
    );
    emailCtrl.dispose();
    codeCtrl.dispose();
    newPassCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = MatCareTheme.pageColor(context);
    final surface = MatCareTheme.surfaceColor(context);
    final border = MatCareTheme.borderColor(context);
    final text = MatCareTheme.textColor(context);
    final muted = MatCareTheme.mutedColor(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text('Partner Sign In'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacementNamed('/login');
            }
          },
        ),
      ),
      body: SafeArea(
        child: ResponsiveContent(
          maxWidth: 480,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              Responsive.pagePadding(context),
              16,
              Responsive.pagePadding(context),
              32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3E132B), Color(0xFF230A18)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: MatCareTheme.primaryPink.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: MatCareTheme.primaryPink,
                        child: Icon(
                          Icons.volunteer_activism_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MatCare Partner Portal',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Sign in to follow pregnancy progress and shared updates.',
                              style: TextStyle(
                                color: MatCareTheme.blushPink,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MatCareTheme.emergencyButton.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: MatCareTheme.emergencyButton.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: MatCareTheme.emergencyButton,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_infoMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MatCareTheme.successColor(context).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _infoMessage!,
                      style: TextStyle(
                        color: MatCareTheme.successColor(context),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: border),
                  ),
                  child: _verificationPending
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Verify Sign In',
                              style: TextStyle(
                                color: text,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Enter the code sent to $_verificationIdentifier.',
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _verificationCodeController,
                              decoration: const InputDecoration(
                                labelText: 'Verification Code',
                                prefixIcon: Icon(Icons.pin_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: _busy ? null : _verifySignIn,
                              style: FilledButton.styleFrom(
                                backgroundColor: MatCareTheme.primaryPink,
                                minimumSize: const Size.fromHeight(50),
                              ),
                              child: const Text('Verify & Sign In'),
                            ),
                          ],
                        )
                      : Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _identifierController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Email or Phone Number',
                                  prefixIcon: Icon(Icons.person_outline_rounded),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Enter your email or phone number';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: !_passwordVisible,
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _passwordVisible
                                        ? 'Hide password'
                                        : 'Show password',
                                    icon: Icon(
                                      _passwordVisible
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _passwordVisible = !_passwordVisible,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Enter your password';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: _rememberMe,
                                        activeColor: MatCareTheme.primaryPink,
                                        onChanged: (v) => setState(
                                          () => _rememberMe = v ?? true,
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => setState(
                                          () => _rememberMe = !_rememberMe,
                                        ),
                                        child: Text(
                                          'Remember me',
                                          style: TextStyle(
                                            color: text,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: _openForgotPasswordDialog,
                                    child: const Text('Forgot password?'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              FilledButton(
                                onPressed: _busy ? null : _signIn,
                                style: FilledButton.styleFrom(
                                  backgroundColor: MatCareTheme.primaryPink,
                                  minimumSize: const Size.fromHeight(50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _busy
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Sign In',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 18),

                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'New partner? ',
                      style: TextStyle(color: muted, fontSize: 13.5),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context)
                          .pushReplacementNamed('/partner-register'),
                      child: const Text('Create Partner Account'),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pushReplacementNamed('/login'),
                  child: Text(
                    'Pregnant woman? Sign in to Patient Account',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
