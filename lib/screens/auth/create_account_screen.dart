import 'package:flutter/material.dart';

import '../../services/onboarding_storage.dart';
import '../../theme/app_theme.dart';
import '../../widgets/matcare_widgets.dart';

/// Screen 10 of 10 — Create Account.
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
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }
    return null;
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
      return 'Please enter a password';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please re-enter your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> _handleCreateAccount() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please check your details and fill in all required fields.'),
          backgroundColor: MatCareTheme.primaryPink,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Persist the user's name into the profile draft so the home screen
      // can greet them by name.
      final draft = await OnboardingStorage.loadProfileDraft();
      await OnboardingStorage.saveProfileDraft(
        draft.copyWith(userName: _nameController.text.trim()),
      );

      // Mark the intro slides as seen so the splash never loops back.
      await OnboardingStorage.markOnboardingComplete();

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/health-onboarding');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create account: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSocialAuth(String provider) async {
    setState(() => _isLoading = true);
    try {
      final draft = await OnboardingStorage.loadProfileDraft();
      await OnboardingStorage.saveProfileDraft(
        draft.copyWith(userName: draft.userName ?? '$provider User'),
      );
      await OnboardingStorage.markOnboardingComplete();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/health-onboarding');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to sign up with $provider: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 16.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),

                  // Centered MatCare Logo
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

                  const SizedBox(height: 48),

                  // Heading: Create your account
                  Text(
                    'Create your',
                    style: MatCareTheme.headlineWhite(fontSize: 34),
                  ),
                  Text(
                    'account',
                    style: MatCareTheme.headlineAccent(fontSize: 34),
                  ),

                  const SizedBox(height: 24),

                  // Full name
                  FormInput(
                    label: 'Full name',
                    hint: 'Amara Osei-Bonsu',
                    controller: _nameController,
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    validator: _validateName,
                  ),

                  const SizedBox(height: 16),

                  // Email
                  FormInput(
                    label: 'Email address',
                    hint: 'you@example.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: _validateEmail,
                  ),

                  const SizedBox(height: 16),

                  // Password
                  FormInput(
                    label: 'Password',
                    hint: 'Min. 8 characters',
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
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

                  const SizedBox(height: 16),

                  // Confirm Password
                  FormInput(
                    label: 'Confirm password',
                    hint: 'Re-enter password',
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    validator: _validateConfirmPassword,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: MatCareTheme.secondaryText,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirm = !_obscureConfirm;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Create Account Button
                  PrimaryButton(
                    label: 'Create Account',
                    loading: _isLoading,
                    onTap: _handleCreateAccount,
                  ),

                  const SizedBox(height: 18),

                  // Sign-in link
                  Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Navigator.of(context).pushReplacementNamed('/login');
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: MatCareTheme.captionText.copyWith(fontSize: 14),
                            children: [
                              const TextSpan(text: 'Already have an account? '),
                              TextSpan(
                                text: 'Sign in',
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

                  const SizedBox(height: 24),

                  // Divider with "or continue with"
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: MatCareTheme.border,
                          thickness: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14.0),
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

                  const SizedBox(height: 20),

                  // Google sign-up.
                  SocialAuthButton(
                    provider: SocialProvider.google,
                    onTap: () => _handleSocialAuth('Google'),
                  ),

                  const SizedBox(height: 12),

                  // Apple sign-up.
                  SocialAuthButton(
                    provider: SocialProvider.apple,
                    onTap: () => _handleSocialAuth('Apple'),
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
