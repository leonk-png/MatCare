import 'package:flutter/material.dart';

import '../../services/clerk_auth_service.dart';
import '../../services/auth_notifier.dart';
import '../../services/matcare_notification_service.dart';
import '../../services/onboarding_storage.dart';
import '../../services/profile_sync_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/matcare_widgets.dart' show GoogleBrandMark;

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _verificationCodeController = TextEditingController();
  final _auth = ClerkAuthService();
  bool _busy = false;
  bool _passwordVisible = false;
  bool _verificationPending = false;
  String? _verificationIdentifier;
  String? _socialBusyProvider;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedEmail();
  }

  Future<void> _loadSavedEmail() async {
    try {
      final savedEmail = await OnboardingStorage.getLastEmail();
      if (mounted &&
          savedEmail != null &&
          savedEmail.isNotEmpty &&
          _emailController.text.isEmpty) {
        _emailController.text = savedEmail;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _verificationCodeController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final current = await _auth.currentUser();
      if (!mounted) {
        return;
      }
      if (current == null) {
        throw StateError('Could not restore the signed-in session.');
      }
      await AuthNotifier.instance.refresh();
      final syncedProfile = await ProfileSyncService.syncAfterAuth(current);
      try {
        await MatCareNotificationService.instance.syncDeviceToken();
      } catch (error) {
        debugPrint('Notification registration after sign-in failed: $error');
      }
      if (!mounted) return;
      final args = ModalRoute.of(context)?.settings.arguments;
      final redirectTo = (args is Map<String, dynamic>)
          ? args['redirectTo'] as String?
          : null;
      final target = (redirectTo != null && redirectTo.isNotEmpty)
          ? redirectTo
          : (syncedProfile.onboardingComplete ? '/home' : '/health-onboarding');
      Navigator.of(context).pushNamedAndRemoveUntil(target, (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error is ClerkSignInVerificationPending) {
          _verificationPending = true;
          _verificationIdentifier =
              error.safeIdentifier ?? _emailController.text.trim();
          _error = null;
        } else {
          final raw = error
              .toString()
              .replaceFirst('Exception: ', '')
              .replaceFirst('Error: ', '')
              .trim();
          _error =
              raw.contains('[object Object]') ||
                  raw.isEmpty ||
                  raw.toLowerCase().contains('unexpected authentication error')
              ? 'Incorrect email or password. Please check your credentials and try again.'
              : raw;
        }
      });
    }
  }

  Future<void> _verifySignIn() async {
    final code = _verificationCodeController.text.trim();
    if (code.isEmpty) {
      setState(
        () => _error = 'Enter the verification code sent to your email.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.verifySignIn(code);
      final current = await _auth.currentUser();
      if (!mounted) return;
      if (current == null) {
        throw StateError('Could not restore the signed-in session.');
      }
      await AuthNotifier.instance.refresh();
      final syncedProfile = await ProfileSyncService.syncAfterAuth(current);
      try {
        await MatCareNotificationService.instance.syncDeviceToken();
      } catch (error) {
        debugPrint('Notification registration after sign-in failed: $error');
      }
      if (!mounted) return;
      final args = ModalRoute.of(context)?.settings.arguments;
      final redirectTo = (args is Map<String, dynamic>)
          ? args['redirectTo'] as String?
          : null;
      final target = (redirectTo != null && redirectTo.isNotEmpty)
          ? redirectTo
          : (syncedProfile.onboardingComplete ? '/home' : '/health-onboarding');
      Navigator.of(context).pushNamedAndRemoveUntil(target, (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        final raw = error
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('Error: ', '')
            .trim();
        _error = raw.contains('[object Object]') || raw.isEmpty
            ? 'Incorrect verification code. Please check your email and try again.'
            : raw;
      });
    }
  }

  Future<void> _resendCode() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.resendSignInCode();
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A new verification code has been sent to your email.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.toString().replaceFirst('Exception: ', '').trim();
      });
    }
  }

  Future<void> _signInSocial(String provider) async {
    if (_busy || _socialBusyProvider != null) return;
    setState(() {
      _socialBusyProvider = provider;
      _error = null;
    });
    try {
      await _auth.signInSocial(
        provider: provider,
        callbackURL: 'matcare://oauth-callback',
      );
      await AuthNotifier.instance.refresh();
      if (mounted) setState(() => _socialBusyProvider = null);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        final message = error.toString().replaceFirst('Exception: ', '');
        _error = message.toLowerCase().contains('provider')
            ? 'This social sign-in provider is not configured in Clerk yet.'
            : message;
        _socialBusyProvider = null;
      });
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final emailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final codeController = TextEditingController();
    final newPasswordController = TextEditingController();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool busy = false;
        bool stepCode = false;
        bool newPasswordVisible = false;
        String? dialogError;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> sendCode() async {
              final email = emailController.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                setDialogState(
                  () => dialogError = 'Enter a valid email address.',
                );
                return;
              }
              setDialogState(() {
                busy = true;
                dialogError = null;
              });
              try {
                await _auth.requestPasswordReset(email);
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  busy = false;
                  stepCode = true;
                });
              } catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  busy = false;
                  dialogError = e.toString().replaceFirst('Exception: ', '');
                });
              }
            }

            Future<void> completeReset() async {
              final code = codeController.text.trim();
              final pass = newPasswordController.text;
              if (code.isEmpty) {
                setDialogState(
                  () => dialogError =
                      'Enter the verification code from your email.',
                );
                return;
              }
              if (pass.length < 8) {
                setDialogState(
                  () => dialogError = 'Password must be at least 8 characters.',
                );
                return;
              }
              setDialogState(() {
                busy = true;
                dialogError = null;
              });
              try {
                await _auth.completePasswordReset(
                  code: code,
                  newPassword: pass,
                );
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Password updated successfully! Welcome back.',
                    ),
                  ),
                );
                final args = ModalRoute.of(context)?.settings.arguments;
                final redirectTo = (args is Map<String, dynamic>)
                    ? args['redirectTo'] as String?
                    : null;
                final target = (redirectTo != null && redirectTo.isNotEmpty)
                    ? redirectTo
                    : '/home';
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(target, (_) => false);
              } catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  busy = false;
                  dialogError = e.toString().replaceFirst('Exception: ', '');
                });
              }
            }

            return AlertDialog(
              backgroundColor: MatCareTheme.cardSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                stepCode ? 'Enter verification code' : 'Reset your password',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        stepCode
                            ? 'We sent a verification code to ${emailController.text.trim()}. Enter the code and your new password below.'
                            : 'Enter the email address associated with your account and we\'ll send you a password reset code.',
                        style: MatCareTheme.bodyText,
                      ),
                      const SizedBox(height: 16),
                      if (!stepCode) ...[
                        Text('EMAIL ADDRESS', style: MatCareTheme.fieldLabel),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: MatCareTheme.inputDecoration(
                            context: context,
                            hint: 'you@example.com',
                            prefix: const Icon(Icons.mail_outline),
                          ),
                        ),
                      ] else ...[
                        Text(
                          'VERIFICATION CODE',
                          style: MatCareTheme.fieldLabel,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: codeController,
                          keyboardType: TextInputType.number,
                          decoration: MatCareTheme.inputDecoration(
                            context: context,
                            hint: 'Enter verification code',
                            prefix: const Icon(Icons.pin_outlined),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text('NEW PASSWORD', style: MatCareTheme.fieldLabel),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: newPasswordController,
                          obscureText: !newPasswordVisible,
                          decoration: MatCareTheme.inputDecoration(
                            context: context,
                            hint: 'At least 8 characters',
                            prefix: const Icon(Icons.lock_outline),
                            suffix: IconButton(
                              icon: Icon(
                                newPasswordVisible
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () => setDialogState(
                                () => newPasswordVisible = !newPasswordVisible,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (dialogError != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          dialogError!,
                          style: TextStyle(
                            color: MatCareTheme.emergency,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : (stepCode ? completeReset : sendCode),
                  style: FilledButton.styleFrom(
                    backgroundColor: MatCareTheme.primaryPink,
                  ),
                  child: busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(stepCode ? 'Reset & sign in' : 'Send code'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = MatCareTheme.secondaryText;
    final enabled = ClerkAuthService.isAvailable;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: MatCareTheme.screenGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    _AuthBrandMark(),
                    const SizedBox(height: 28),
                    Text(
                      'Welcome back',
                      style: MatCareTheme.headlineWhite(fontSize: 32),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in to continue your MatCare journey',
                      textAlign: TextAlign.center,
                      style: MatCareTheme.bodyText,
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: MatCareTheme.cardSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: MatCareTheme.border.withValues(alpha: .7),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .12),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_verificationPending) ...[
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: MatCareTheme.primaryPink.withValues(
                                      alpha: .12,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: MatCareTheme.primaryPink
                                          .withValues(alpha: .35),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.verified_user_outlined,
                                        color: MatCareTheme.primaryPink,
                                        size: 26,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Verify Your Device',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'A 6-digit verification code was sent to ${_verificationIdentifier ?? _emailController.text.trim()}. Enter it below to finish signing in.',
                                              style: MatCareTheme.captionText
                                                  .copyWith(
                                                    color: Colors.white70,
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
                                Text(
                                  'VERIFICATION CODE',
                                  style: MatCareTheme.fieldLabel,
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _verificationCodeController,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [
                                    AutofillHints.oneTimeCode,
                                  ],
                                  onFieldSubmitted: (_) => _verifySignIn(),
                                  decoration: MatCareTheme.inputDecoration(
                                    context: context,
                                    hint: 'Enter 6-digit code',
                                    prefix: Icon(
                                      Icons.pin_outlined,
                                      color: muted,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => setState(
                                              () =>
                                                  _verificationPending = false,
                                            ),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 4,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: Text(
                                        'Back to sign in',
                                        style: TextStyle(
                                          color: MatCareTheme.secondaryText,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _busy ? null : _resendCode,
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 4,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: Text(
                                        'Resend code',
                                        style: TextStyle(
                                          color: MatCareTheme.accentHeadline,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 14),
                                  _AuthError(message: _error!),
                                ],
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 54,
                                  child: FilledButton(
                                    onPressed: _busy ? null : _verifySignIn,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: MatCareTheme.primaryPink,
                                      foregroundColor: Colors.white,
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
                                            'Verify & Sign in',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ),
                              ] else ...[
                                _SocialAuthButton(
                                  label: 'Continue with Google',
                                  icon: Icons.g_mobiledata_rounded,
                                  loading: _socialBusyProvider == 'google',
                                  enabled:
                                      enabled &&
                                      ClerkAuthService.isGoogleEnabled &&
                                      !_busy &&
                                      _socialBusyProvider == null,
                                  onPressed: () => _signInSocial('google'),
                                ),
                                const SizedBox(height: 10),
                                _SocialAuthButton(
                                  label: 'Continue with Apple',
                                  icon: Icons.apple,
                                  loading: _socialBusyProvider == 'apple',
                                  enabled:
                                      enabled &&
                                      ClerkAuthService.isAppleEnabled &&
                                      !_busy &&
                                      _socialBusyProvider == null,
                                  onPressed: () => _signInSocial('apple'),
                                ),
                                const SizedBox(height: 20),
                                _AuthDivider(color: muted),
                                const SizedBox(height: 20),
                                Text(
                                  'EMAIL ADDRESS',
                                  style: MatCareTheme.fieldLabel,
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  decoration: MatCareTheme.inputDecoration(
                                    context: context,
                                    hint: 'you@example.com',
                                    prefix: Icon(
                                      Icons.mail_outline,
                                      color: muted,
                                    ),
                                  ),
                                  validator: (value) {
                                    final email = value?.trim() ?? '';
                                    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                            .hasMatch(email)
                                        ? null
                                        : 'Enter a valid email address.';
                                  },
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'PASSWORD',
                                  style: MatCareTheme.fieldLabel,
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: !_passwordVisible,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onFieldSubmitted: (_) => _signIn(),
                                  decoration: MatCareTheme.inputDecoration(
                                    context: context,
                                    hint: 'Enter your password',
                                    prefix: Icon(
                                      Icons.lock_outline,
                                      color: muted,
                                    ),
                                    suffix: IconButton(
                                      tooltip: _passwordVisible
                                          ? 'Hide password'
                                          : 'Show password',
                                      onPressed: () => setState(
                                        () => _passwordVisible =
                                            !_passwordVisible,
                                      ),
                                      icon: Icon(
                                        _passwordVisible
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        color: muted,
                                      ),
                                    ),
                                  ),
                                  validator: (value) =>
                                      value == null || value.isEmpty
                                      ? 'Enter your password.'
                                      : null,
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed:
                                        _busy ||
                                            _socialBusyProvider != null ||
                                            !enabled
                                        ? null
                                        : _showForgotPasswordDialog,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 6,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: Text(
                                      'Forgot password?',
                                      style: TextStyle(
                                        color: MatCareTheme.accentHeadline,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 16),
                                  _AuthError(message: _error!),
                                ],
                                if (!enabled) ...[
                                  const SizedBox(height: 14),
                                  _AuthNotice(
                                    message: !ClerkAuthService.isSupported
                                        ? 'Sign-in is available in the Flutter web app.'
                                        : 'Sign-in is not configured for this build.',
                                  ),
                                ],
                                const SizedBox(height: 22),
                                SizedBox(
                                  height: 54,
                                  child: FilledButton(
                                    onPressed:
                                        _busy ||
                                            _socialBusyProvider != null ||
                                            !enabled
                                        ? null
                                        : _signIn,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: MatCareTheme.primaryPink,
                                      foregroundColor: Colors.white,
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
                                            'Sign in',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'New to MatCare? ',
                          style: MatCareTheme.footerText,
                        ),
                        TextButton(
                          onPressed: _busy || _socialBusyProvider != null
                              ? null
                              : () =>
                                    Navigator.of(context)
                                        .pushReplacementNamed('/register'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          child: Text(
                            'Create an account',
                            style: MatCareTheme.footerLink,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _busy || _socialBusyProvider != null
                          ? null
                          : () => Navigator.of(context)
                              .pushNamed('/partner-login'),
                      icon: const Icon(
                        Icons.volunteer_activism_outlined,
                        size: 16,
                        color: MatCareTheme.primaryPink,
                      ),
                      label: Text(
                        'Partner Portal Sign In',
                        style: MatCareTheme.footerLink,
                      ),
                    ),
                    if (!ClerkAuthService.isGoogleEnabled ||
                        !ClerkAuthService.isAppleEnabled)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Social sign-in options are managed by your administrator.',
                          textAlign: TextAlign.center,
                          style: MatCareTheme.captionText,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthBrandMark extends StatelessWidget {
  const _AuthBrandMark();
  @override
  Widget build(BuildContext context) =>
      Image.asset('logo.png', width: 104, height: 104, fit: BoxFit.contain);
}

class _SocialAuthButton extends StatelessWidget {
  const _SocialAuthButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.enabled,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final bool loading;
  final bool enabled;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isGoogle = label.toLowerCase().contains('google');
    final background = isGoogle
        ? const Color(0xFFFFFFFF)
        : (dark ? Colors.white : Colors.black);
    final foreground = isGoogle
        ? const Color(0xFF000000)
        : (dark ? Colors.black : Colors.white);
    final border = isGoogle ? const Color(0xFFDADCE0) : background;
    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style:
          OutlinedButton.styleFrom(
            foregroundColor: foreground,
            backgroundColor: background,
            minimumSize: const Size.fromHeight(52),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            side: BorderSide(color: border, width: 1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
            overlayColor: isGoogle
                ? const Color(0xFFF8F9FA)
                : foreground.withValues(alpha: .08),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ).copyWith(
            backgroundColor: isGoogle
                ? WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.hovered) ||
                        states.contains(WidgetState.pressed)) {
                      return const Color(0xFFF8F9FA);
                    }
                    return const Color(0xFFFFFFFF);
                  })
                : null,
            side: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.focused)) {
                return const BorderSide(color: Color(0xFF4285F4), width: 2);
              }
              if (states.contains(WidgetState.disabled)) {
                return BorderSide(color: border.withValues(alpha: .45));
              }
              return BorderSide(color: border, width: 1);
            }),
          ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (loading)
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
              ),
            )
          else if (isGoogle)
            const GoogleBrandMark(size: 20)
          else
            Icon(icon, size: 22, color: foreground),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthDivider extends StatelessWidget {
  const _AuthDivider({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Divider(color: color.withValues(alpha: .35))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'OR SIGN IN WITH EMAIL',
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: .8,
          ),
        ),
      ),
      Expanded(child: Divider(color: color.withValues(alpha: .35))),
    ],
  );
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.error.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.error_outline,
          size: 18,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

class _AuthNotice extends StatelessWidget {
  const _AuthNotice({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Text(
    message,
    textAlign: TextAlign.center,
    style: MatCareTheme.captionText,
  );
}
