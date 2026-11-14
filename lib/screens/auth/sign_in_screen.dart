import 'package:flutter/material.dart';

import '../../services/clerk_auth_service.dart';
import '../../services/matcare_notification_service.dart';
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
  final _auth = ClerkAuthService();
  bool _busy = false;
  bool _passwordVisible = false;
  String? _socialBusyProvider;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
      try {
        await MatCareNotificationService.instance.syncDeviceToken();
      } catch (error) {
        debugPrint('Notification registration after sign-in failed: $error');
      }
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.toString().replaceFirst('Exception: ', '');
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
      await _auth.signInSocial(provider: provider, callbackURL: '/');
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
                                decoration: MatCareTheme.inputDecoration(context: context, hint: 'you@example.com',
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
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) => _signIn(),
                                decoration: MatCareTheme.inputDecoration(context: context, hint: 'Enter your password',
                                  prefix: Icon(
                                    Icons.lock_outline,
                                    color: muted,
                                  ),
                                  suffix: IconButton(
                                    tooltip: _passwordVisible
                                        ? 'Hide password'
                                        : 'Show password',
                                    onPressed: () => setState(
                                      () =>
                                          _passwordVisible = !_passwordVisible,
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
