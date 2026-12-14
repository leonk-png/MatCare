import 'package:flutter/material.dart';

import '../../services/clerk_auth_service.dart';
import '../../services/auth_notifier.dart';
import '../../services/onboarding_storage.dart';
import '../../services/profile_sync_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/matcare_widgets.dart' show GoogleBrandMark;

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _verificationCodeController = TextEditingController();
  final _auth = ClerkAuthService();
  bool _busy = false;
  bool _passwordVisible = false;
  bool _verificationPending = false;
  String? _socialBusyProvider;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _verificationCodeController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_busy ||
        _socialBusyProvider != null ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = await _auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
      );
      final current = await _auth.currentUser();
      if (!mounted) return;
      if (current == null || current.id != created.id) {
        setState(() {
          _busy = false;
          _error = 'Your account was created. Please sign in to continue.';
        });
        return;
      }
      await AuthNotifier.instance.refresh();
      final synced = await ProfileSyncService.syncAfterAuth(current);
      final enteredName = _nameController.text.trim();
      if (enteredName.isNotEmpty &&
          (synced.userName == null || synced.userName!.trim().isEmpty)) {
        await OnboardingStorage.saveProfileDraft(
          synced.copyWith(userName: enteredName),
        );
      }
      if (!mounted) return;
      final args = ModalRoute.of(context)?.settings.arguments;
      final redirectTo = (args is Map<String, dynamic>)
          ? args['redirectTo'] as String?
          : null;
      final target = (redirectTo != null && redirectTo.isNotEmpty)
          ? redirectTo
          : (synced.onboardingComplete ? '/home' : '/health-onboarding');
      Navigator.of(context).pushNamedAndRemoveUntil(target, (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error is ClerkEmailVerificationPending) {
          _verificationPending = true;
          _error = 'We sent a verification code to your email.';
        } else {
          _error = _friendlyError(error);
        }
      });
    }
  }

  Future<void> _verifyEmail() async {
    if (_busy || _verificationCodeController.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.verifySignUp(_verificationCodeController.text);
      final current = await _auth.currentUser();
      await AuthNotifier.instance.refresh();
      var target = '/health-onboarding';
      if (current != null) {
        final synced = await ProfileSyncService.syncAfterAuth(current);
        final enteredName = _nameController.text.trim();
        if (enteredName.isNotEmpty &&
            (synced.userName == null || synced.userName!.trim().isEmpty)) {
          await OnboardingStorage.saveProfileDraft(
            synced.copyWith(userName: enteredName),
          );
        }
        if (synced.onboardingComplete) {
          target = '/home';
        }
      }
      if (!mounted) return;
      final args = ModalRoute.of(context)?.settings.arguments;
      final redirectTo = (args is Map<String, dynamic>)
          ? args['redirectTo'] as String?
          : null;
      final finalTarget = (redirectTo != null && redirectTo.isNotEmpty)
          ? redirectTo
          : target;
      Navigator.of(context).pushNamedAndRemoveUntil(finalTarget, (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _friendlyError(error);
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
      if (mounted) {
        setState(() => _socialBusyProvider = null);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _socialBusyProvider = null;
        _error = _friendlyError(error);
      });
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('already exists') ||
        text.contains('already been taken')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (text.contains('CLERK_PUBLISHABLE_KEY')) return text;
    if (text.contains('web build')) {
      return 'Email signup is currently available in the web app.';
    }
    return text.replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    final muted = MatCareTheme.secondaryText;
    final enabled = ClerkAuthService.isSignUpAvailable;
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
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: MatCareTheme.primaryPink.withValues(
                              alpha: .3,
                            ),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'logo.png',
                        fit: BoxFit.contain,
                        semanticLabel: 'MatCare logo',
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.favorite_rounded,
                              color: MatCareTheme.primaryPink,
                              size: 32,
                            ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'A little care starts here',
                      textAlign: TextAlign.center,
                      style: MatCareTheme.headlineWhite(fontSize: 30),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create your account and make MatCare yours',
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
                              _RegisterSocialButton(
                                label: 'Continue with Google',
                                icon: Icons.g_mobiledata_rounded,
                                loading: _socialBusyProvider == 'google',
                                enabled:
                                    ClerkAuthService.isGoogleEnabled &&
                                    !_busy &&
                                    _socialBusyProvider == null,
                                onPressed: () => _signInSocial('google'),
                              ),
                              const SizedBox(height: 10),
                              _RegisterSocialButton(
                                label: 'Continue with Apple',
                                icon: Icons.apple,
                                loading: _socialBusyProvider == 'apple',
                                enabled:
                                    ClerkAuthService.isAppleEnabled &&
                                    !_busy &&
                                    _socialBusyProvider == null,
                                onPressed: () => _signInSocial('apple'),
                              ),
                              const SizedBox(height: 20),
                              _RegisterDivider(color: muted),
                              const SizedBox(height: 20),
                              Text('YOUR NAME', style: MatCareTheme.fieldLabel),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.name],
                                decoration: MatCareTheme.inputDecoration(
                                  context: context,
                                  hint: 'How should we call you?',
                                  prefix: Icon(
                                    Icons.person_outline,
                                    color: muted,
                                  ),
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? 'Enter your name.'
                                    : null,
                              ),
                              if (_verificationPending) ...[
                                const SizedBox(height: 16),
                                Text(
                                  'EMAIL VERIFICATION CODE',
                                  style: MatCareTheme.fieldLabel,
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _verificationCodeController,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _verifyEmail(),
                                  decoration: MatCareTheme.inputDecoration(
                                    context: context,
                                    hint: 'Enter the code from your email',
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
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
                              Text('PASSWORD', style: MatCareTheme.fieldLabel),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: !_passwordVisible,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                onFieldSubmitted: (_) => _signUp(),
                                decoration:
                                    MatCareTheme.inputDecoration(
                                      context: context,
                                      hint: 'At least 8 characters',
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
                                    ).copyWith(
                                      helperText: 'Use at least 8 characters.',
                                    ),
                                validator: (value) => (value?.length ?? 0) < 8
                                    ? 'Use at least 8 characters.'
                                    : null,
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 16),
                                _RegisterError(message: _error!),
                              ],
                              if (!enabled) ...[
                                const SizedBox(height: 14),
                                Text(
                                  !ClerkAuthService.isSupported
                                      ? 'Account creation is available in the Flutter web app.'
                                      : !ClerkAuthService.isAvailable
                                      ? 'Add your Clerk publishable key to enable account access.'
                                      : 'New account creation is disabled for this build.',
                                  textAlign: TextAlign.center,
                                  style: MatCareTheme.captionText,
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
                                      : _verificationPending
                                      ? _verifyEmail
                                      : _signUp,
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
                                      : Text(
                                          _verificationPending
                                              ? 'Verify email'
                                              : 'Create account',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'By continuing, you agree to keep your account information accurate.',
                                textAlign: TextAlign.center,
                                style: MatCareTheme.captionText,
                              ),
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
                          'Already have an account? ',
                          style: MatCareTheme.footerText,
                        ),
                        TextButton(
                          onPressed: _busy || _socialBusyProvider != null
                              ? null
                              : () =>
                                    Navigator.of(context)
                                        .pushReplacementNamed('/login'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          child: Text(
                            'Sign in',
                            style: MatCareTheme.footerLink,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _busy || _socialBusyProvider != null
                          ? null
                          : () => Navigator.of(context)
                              .pushNamed('/partner-register'),
                      icon: const Icon(
                        Icons.volunteer_activism_outlined,
                        size: 16,
                        color: MatCareTheme.primaryPink,
                      ),
                      label: Text(
                        'Register as a Partner',
                        style: MatCareTheme.footerLink,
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

class _RegisterSocialButton extends StatelessWidget {
  const _RegisterSocialButton({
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

class _RegisterDivider extends StatelessWidget {
  const _RegisterDivider({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Divider(color: color.withValues(alpha: .35))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'OR SIGN UP WITH EMAIL',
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

class _RegisterError extends StatelessWidget {
  const _RegisterError({required this.message});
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
