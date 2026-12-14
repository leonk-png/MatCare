import 'package:flutter/material.dart';

import '../../services/auth_notifier.dart';
import '../../services/clerk_auth_service.dart';
import '../../services/matcare_notification_service.dart';
import '../../services/partner_role_controller.dart';
import '../../services/partner_service.dart';
import '../../services/worker_api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

/// Dedicated Partner Sign Up screen.
///
/// Registers a partner account without prompting for the pregnant woman's
/// medical or pregnancy questionnaire, persists partner profile metadata,
/// and redirects directly to the Partner Dashboard.
class PartnerSignUpScreen extends StatefulWidget {
  const PartnerSignUpScreen({
    super.key,
    this.authService,
    this.partnerService,
  });

  final ClerkAuthService? authService;
  final PartnerService? partnerService;

  @override
  State<PartnerSignUpScreen> createState() => _PartnerSignUpScreenState();
}

class _PartnerSignUpScreenState extends State<PartnerSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _verificationCodeController = TextEditingController();

  late final ClerkAuthService _auth = widget.authService ?? ClerkAuthService();
  late final PartnerService _partnerService =
      widget.partnerService ?? PartnerService();

  String _relationship = 'Husband';
  String _country = 'Kenya';
  bool _acceptedTerms = false;
  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;
  bool _busy = false;
  bool _verificationPending = false;
  String? _error;
  String? _successMessage;

  static const _relationships = <String>[
    'Husband',
    'Spouse',
    'Partner',
    'Designated Supporter',
    'Family',
  ];

  static const _countries = <String>[
    'Kenya',
    'Uganda',
    'Tanzania',
    'Rwanda',
    'Nigeria',
    'Ghana',
    'South Africa',
    'United States',
    'United Kingdom',
    'Canada',
    'India',
    'Other',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _verificationCodeController.dispose();
    super.dispose();
  }

  Future<void> _completePartnerSetup() async {
    await matCareRoleController.setRole('partner');
    if (WorkerApiClient.canUseRemoteApi) {
      try {
        await _partnerService.savePartnerProfile(
          fullName: _nameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          country: _country,
          relationship: _relationship,
        );
      } catch (e) {
        debugPrint('Partner profile sync after sign-up failed: $e');
      }
    }
    try {
      await MatCareNotificationService.instance.syncDeviceToken();
    } catch (_) {}
  }

  Future<void> _signUp() async {
    if (_busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedTerms) {
      setState(() {
        _error =
            'Please accept the Terms of Service and Privacy Policy to continue.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _successMessage = null;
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
          _successMessage =
              'Your partner account was created. Please sign in to continue.';
        });
        return;
      }

      await AuthNotifier.instance.refresh();
      await _completePartnerSetup();
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/partner-dashboard', (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error is ClerkEmailVerificationPending) {
          _verificationPending = true;
          _successMessage =
              'We sent a verification code to ${_emailController.text.trim()}.';
        } else {
          _error = error
              .toString()
              .replaceFirst('Exception: ', '')
              .replaceFirst('StateError: ', '')
              .trim();
        }
      });
    }
  }

  Future<void> _verifyCode() async {
    final code = _verificationCodeController.text.trim();
    if (code.isEmpty || _busy) {
      setState(() => _error = 'Enter the verification code sent to your email.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.verifySignUp(code);
      await AuthNotifier.instance.refresh();
      await _completePartnerSetup();
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/partner-dashboard', (_) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('StateError: ', '')
            .trim();
      });
    }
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
        title: const Text('Partner Sign Up'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacementNamed('/partner-login');
            }
          },
        ),
      ),
      body: SafeArea(
        child: ResponsiveContent(
          maxWidth: 520,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              Responsive.pagePadding(context),
              12,
              Responsive.pagePadding(context),
              32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3E132B), Color(0xFF230A18)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: MatCareTheme.primaryPink.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: MatCareTheme.primaryPink,
                        child: Icon(
                          Icons.favorite_rounded,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Join MatCare as a Partner',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Follow pregnancy milestones and support your partner with her explicit approval.',
                              style: TextStyle(
                                color: MatCareTheme.blushPink,
                                fontSize: 12.5,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                if (_error != null) ...[
                  _BannerMessage(
                    message: _error!,
                    isError: true,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_successMessage != null) ...[
                  _BannerMessage(
                    message: _successMessage!,
                    isError: false,
                  ),
                  const SizedBox(height: 12),
                ],

                Material(
                  color: surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _verificationPending
                        ? _buildVerificationStep(text, muted)
                        : _buildRegistrationForm(text, muted),
                  ),
                ),
                const SizedBox(height: 16),

                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Already have a partner account? ',
                      style: TextStyle(color: muted, fontSize: 13.5),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context)
                          .pushReplacementNamed('/partner-login'),
                      child: const Text('Sign In'),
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

  Widget _buildVerificationStep(Color text, Color muted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.mark_email_read_rounded,
          size: 44,
          color: MatCareTheme.primaryPink,
        ),
        const SizedBox(height: 12),
        Text(
          'Verify your email',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: text,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Enter the 6-digit verification code sent to ${_emailController.text.trim()}.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _verificationCodeController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Verification Code',
            prefixIcon: Icon(Icons.pin_outlined),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _verifyCode,
          style: FilledButton.styleFrom(
            backgroundColor: MatCareTheme.primaryPink,
            minimumSize: const Size.fromHeight(50),
          ),
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Verify & Go to Dashboard'),
        ),
      ],
    );
  }

  Widget _buildRegistrationForm(Color text, Color muted) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) {
              if (v == null || v.trim().length < 2) {
                return 'Enter your full name';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.isEmpty || !value.contains('@') || !value.contains('.')) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+254 712 345 678',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: (v) {
              final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
              if (digits.length < 7) {
                return 'Enter a valid phone number';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          DropdownButtonFormField<String>(
            initialValue: _relationship,
            decoration: const InputDecoration(
              labelText: 'Relationship to Pregnant Woman',
              prefixIcon: Icon(Icons.diversity_1_rounded),
            ),
            items: _relationships
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _relationship = v);
            },
          ),
          const SizedBox(height: 14),

          DropdownButtonFormField<String>(
            initialValue: _country,
            decoration: const InputDecoration(
              labelText: 'Country',
              prefixIcon: Icon(Icons.public_rounded),
            ),
            items: _countries
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _country = v);
            },
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _passwordController,
            obscureText: !_passwordVisible,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _passwordVisible ? 'Hide password' : 'Show password',
                icon: Icon(
                  _passwordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () =>
                    setState(() => _passwordVisible = !_passwordVisible),
              ),
            ),
            validator: (v) {
              if (v == null || v.length < 8) {
                return 'Password must be at least 8 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          TextFormField(
            controller: _confirmPasswordController,
            obscureText: !_confirmPasswordVisible,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Confirm Password',
              prefixIcon: const Icon(Icons.lock_reset_rounded),
              suffixIcon: IconButton(
                tooltip:
                    _confirmPasswordVisible ? 'Hide password' : 'Show password',
                icon: Icon(
                  _confirmPasswordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(
                  () => _confirmPasswordVisible = !_confirmPasswordVisible,
                ),
              ),
            ),
            validator: (v) {
              if (v != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          CheckboxListTile(
            value: _acceptedTerms,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: MatCareTheme.primaryPink,
            onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
            title: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'I agree to the ',
                  style: TextStyle(color: text, fontSize: 13),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pushNamed(
                    '/policies',
                    arguments: {'initialTab': 1},
                  ),
                  child: const Text(
                    'Terms of Service',
                    style: TextStyle(
                      color: MatCareTheme.primaryPink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                Text(
                  ' and ',
                  style: TextStyle(color: text, fontSize: 13),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pushNamed(
                    '/policies',
                    arguments: {'initialTab': 0},
                  ),
                  child: const Text(
                    'Privacy Policy',
                    style: TextStyle(
                      color: MatCareTheme.primaryPink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          FilledButton(
            onPressed: _busy ? null : _signUp,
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
                    'Create Account',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BannerMessage extends StatelessWidget {
  const _BannerMessage({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color =
        isError ? MatCareTheme.emergencyButton : MatCareTheme.successColor(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
