import 'package:flutter/material.dart';

import '../../services/onboarding_storage.dart';
import '../../theme/app_theme.dart';
import '../../widgets/matcare_widgets.dart';

/// Screen 9 of 10 — Sign In (Welcome back).
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }

    return null;
  }

  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid email and password to sign in.'),
          backgroundColor: MatCareTheme.primaryPink,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Ensure both routing flags are set so splash always lands on /home.
      await OnboardingStorage.markOnboardingComplete();
      final draft = await OnboardingStorage.loadProfileDraft();
      await OnboardingStorage.saveProfileDraft(
        draft.copyWith(
          userName: draft.userName ?? _emailController.text.split('@').first,
          onboardingComplete: true,
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign in failed: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSocialSignIn(String provider) async {
    setState(() => _isLoading = true);
    try {
      await OnboardingStorage.markOnboardingComplete();
      final draft = await OnboardingStorage.loadProfileDraft();
      await OnboardingStorage.saveProfileDraft(
        draft.copyWith(
          userName: draft.userName ?? '$provider User',
          onboardingComplete: true,
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign in failed: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showForgotPasswordDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MatCareTheme.inputSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reset Password',
          style: MatCareTheme.headlineWhite(fontSize: 20),
        ),
        content: Text(
          'Password reset is not available yet because email delivery '
          'has not been configured. Please contact support for help.',
          style: MatCareTheme.bodySecondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MatCareTheme.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),

                  // Centered MatCare logo.
                  Center(
                    child: Image.asset(
                      'logo.png',
                      width: 100,
                      height: 100,
                      semanticLabel: 'MatCare',
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.favorite_rounded,
                        size: 72,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Heading.
                  Text(
                    'Welcome',
                    style: MatCareTheme.headlineWhite(fontSize: 34),
                  ),
                  Text(
                    'back',
                    style: MatCareTheme.headlineAccent(fontSize: 34),
                  ),

                  const SizedBox(height: 28),

                  // Email input.
                  FormInput(
                    label: 'Email address',
                    hint: 'you@example.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: _validateEmail,
                  ),

                  const SizedBox(height: 18),

                  // Password input with visibility toggle.
                  FormInput(
                    label: 'Password',
                    hint: 'Your password',
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    validator: _validatePassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: MatCareTheme.secondaryText,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Forgot password link.
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showForgotPasswordDialog,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Forgot password?',
                        style: MatCareTheme.captionText.copyWith(
                          color: MatCareTheme.accentBlush,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Sign In button.
                  PrimaryButton(
                    label: 'Sign In',
                    loading: _isLoading,
                    onTap: _handleSignIn,
                  ),

                  const SizedBox(height: 20),

                  // Create account link.
                  Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Navigator.of(context).pushReplacementNamed('/register');
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: MatCareTheme.captionText.copyWith(fontSize: 14),
                            children: [
                              const TextSpan(text: "Don't have an account? "),
                              TextSpan(
                                text: 'Create account',
                                style: TextStyle(
                                  color: MatCareTheme.accentBlush,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Divider with "or continue with".
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: MatCareTheme.border,
                          thickness: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'or continue with',
                          style: MatCareTheme.captionText,
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: MatCareTheme.border,
                          thickness: 1,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Google sign-in.
                  SocialAuthButton(
                    provider: SocialProvider.google,
                    onTap: () => _handleSocialSignIn('Google'),
                  ),

                  const SizedBox(height: 12),

                  // Apple sign-in.
                  SocialAuthButton(
                    provider: SocialProvider.apple,
                    onTap: () => _handleSocialSignIn('Apple'),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
