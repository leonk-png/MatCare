import 'package:flutter/material.dart';

import '../../services/clerk_auth_service.dart';
import '../../theme/app_theme.dart';

/// Allows an authenticated user to set a new password by going through the
/// standard Clerk reset flow:
///   1. The screen auto-requests the reset code using the user's email.
///   2. User enters the code that arrives in their inbox.
///   3. User enters and confirms a new password.
///   4. On success the session is kept active and the screen pops.
///
/// Route: `/change-password`
/// Guard: must be wrapped by [AuthGuard] in the route table.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _auth = ClerkAuthService();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmController = TextEditingController();

  _Step _step = _Step.sendingCode;
  bool _busy = false;
  bool _newPasswordVisible = false;
  bool _confirmVisible = false;
  String? _error;
  String? _userEmail;

  @override
  void initState() {
    super.initState();
    _loadEmailAndSend();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────

  Future<void> _loadEmailAndSend() async {
    setState(() {
      _busy = true;
      _error = null;
      _step = _Step.sendingCode;
    });
    try {
      final user = await _auth.currentUser();
      if (!mounted) return;
      if (user == null || user.email.isEmpty) {
        setState(() {
          _busy = false;
          _error = 'Could not determine your email address. Please sign in again.';
          _step = _Step.error;
        });
        return;
      }
      _userEmail = user.email;
      await _auth.requestPasswordReset(user.email);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _step = _Step.enterCode;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _friendly(e);
        _step = _Step.error;
      });
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────

  Future<void> _resendCode() async {
    if (_userEmail == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.requestPasswordReset(_userEmail!);
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('A new code has been sent to $_userEmail');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _friendly(e);
      });
    }
  }

  Future<void> _submit() async {
    final code = _codeController.text.trim();
    final newPass = _newPasswordController.text;
    final confirm = _confirmController.text;

    if (code.isEmpty) {
      setState(() => _error = 'Enter the code sent to your email.');
      return;
    }
    if (newPass.length < 8) {
      setState(() => _error = 'New password must be at least 8 characters.');
      return;
    }
    if (newPass != confirm) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await _auth.completePasswordReset(code: code, newPassword: newPass);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _step = _Step.success;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _friendly(e);
      });
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────

  String _friendly(Object e) {
    final raw = e.toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Error: ', '')
        .trim();
    if (raw.contains('[object Object]') || raw.isEmpty) {
      return 'Something went wrong. Please try again.';
    }
    return raw;
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: MatCareTheme.screenGradient),
        child: SafeArea(
          child: Column(
            children: [
              // ── App bar ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Change Password',
                      style: MatCareTheme.headlineWhite(fontSize: 22),
                    ),
                  ],
                ),
              ),

              // ── Body ─────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: _buildBody(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (_step) {
      _Step.sendingCode => _SendingCodeView(busy: _busy, error: _error),
      _Step.enterCode   => _EnterCodeView(
          email: _userEmail ?? '',
          busy: _busy,
          error: _error,
          codeController: _codeController,
          newPasswordController: _newPasswordController,
          confirmController: _confirmController,
          newPasswordVisible: _newPasswordVisible,
          confirmVisible: _confirmVisible,
          onToggleNewPasswordVisible: () =>
              setState(() => _newPasswordVisible = !_newPasswordVisible),
          onToggleConfirmVisible: () =>
              setState(() => _confirmVisible = !_confirmVisible),
          onResend: _resendCode,
          onSubmit: _submit,
        ),
      _Step.success => _SuccessView(
          onDone: () => Navigator.of(context).pop(),
        ),
      _Step.error => _ErrorView(
          message: _error ?? 'An error occurred.',
          onRetry: _loadEmailAndSend,
        ),
    };
  }
}

// ── Step enum ──────────────────────────────────────────────────────────────────

enum _Step { sendingCode, enterCode, success, error }

// ── Sending code ───────────────────────────────────────────────────────────────

class _SendingCodeView extends StatelessWidget {
  const _SendingCodeView({required this.busy, this.error});
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: 48),
      if (busy) ...[
        const SizedBox.square(
          dimension: 32,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: MatCareTheme.primaryPink,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Sending a reset code to your email…',
          textAlign: TextAlign.center,
          style: MatCareTheme.bodyText,
        ),
      ] else if (error != null) ...[
        _ErrorChip(message: error!),
      ],
    ],
  );
}

// ── Enter code ─────────────────────────────────────────────────────────────────

class _EnterCodeView extends StatelessWidget {
  const _EnterCodeView({
    required this.email,
    required this.busy,
    required this.error,
    required this.codeController,
    required this.newPasswordController,
    required this.confirmController,
    required this.newPasswordVisible,
    required this.confirmVisible,
    required this.onToggleNewPasswordVisible,
    required this.onToggleConfirmVisible,
    required this.onResend,
    required this.onSubmit,
  });

  final String email;
  final bool busy;
  final String? error;
  final TextEditingController codeController;
  final TextEditingController newPasswordController;
  final TextEditingController confirmController;
  final bool newPasswordVisible;
  final bool confirmVisible;
  final VoidCallback onToggleNewPasswordVisible;
  final VoidCallback onToggleConfirmVisible;
  final VoidCallback onResend;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final muted = MatCareTheme.secondaryText;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: MatCareTheme.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: MatCareTheme.border.withValues(alpha: .7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .12),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Info banner ────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: MatCareTheme.primaryPink.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: MatCareTheme.primaryPink.withValues(alpha: .3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.mail_lock_outlined,
                  color: MatCareTheme.primaryPink,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'We sent a 6-digit reset code to $email. Enter it and your new password below.',
                    style: MatCareTheme.captionText
                        .copyWith(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Code field ─────────────────────────────────────────
          Text('VERIFICATION CODE', style: MatCareTheme.fieldLabel),
          const SizedBox(height: 8),
          TextFormField(
            controller: codeController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: MatCareTheme.inputDecoration(
              context: context,
              hint: 'Enter 6-digit code',
              prefix: Icon(Icons.pin_outlined, color: muted),
            ),
          ),

          // ── Resend ─────────────────────────────────────────────
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : onResend,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
          ),
          const SizedBox(height: 4),

          // ── New password ───────────────────────────────────────
          Text('NEW PASSWORD', style: MatCareTheme.fieldLabel),
          const SizedBox(height: 8),
          TextFormField(
            controller: newPasswordController,
            obscureText: !newPasswordVisible,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            decoration: MatCareTheme.inputDecoration(
              context: context,
              hint: 'At least 8 characters',
              prefix: Icon(Icons.lock_outline, color: muted),
              suffix: IconButton(
                tooltip: newPasswordVisible ? 'Hide' : 'Show',
                icon: Icon(
                  newPasswordVisible
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: muted,
                ),
                onPressed: onToggleNewPasswordVisible,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ── Confirm password ───────────────────────────────────
          Text('CONFIRM NEW PASSWORD', style: MatCareTheme.fieldLabel),
          const SizedBox(height: 8),
          TextFormField(
            controller: confirmController,
            obscureText: !confirmVisible,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => onSubmit(),
            decoration: MatCareTheme.inputDecoration(
              context: context,
              hint: 'Repeat new password',
              prefix: Icon(Icons.lock_outline, color: muted),
              suffix: IconButton(
                tooltip: confirmVisible ? 'Hide' : 'Show',
                icon: Icon(
                  confirmVisible ? Icons.visibility_off : Icons.visibility,
                  color: muted,
                ),
                onPressed: onToggleConfirmVisible,
              ),
            ),
          ),

          // ── Error ──────────────────────────────────────────────
          if (error != null) ...[
            const SizedBox(height: 14),
            _ErrorChip(message: error!),
          ],

          const SizedBox(height: 22),

          // ── Submit button ──────────────────────────────────────
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: busy ? null : onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: MatCareTheme.primaryPink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Update Password',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Success ────────────────────────────────────────────────────────────────────

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.onDone});
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: 56),
      Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: MatCareTheme.success.withValues(alpha: .15),
        ),
        child: const Icon(
          Icons.check_rounded,
          color: MatCareTheme.success,
          size: 40,
        ),
      ),
      const SizedBox(height: 20),
      Text(
        'Password updated!',
        style: MatCareTheme.headlineWhite(fontSize: 24),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 8),
      Text(
        'Your password has been changed successfully. You are still signed in.',
        textAlign: TextAlign.center,
        style: MatCareTheme.bodyText,
      ),
      const SizedBox(height: 32),
      FilledButton.icon(
        onPressed: onDone,
        style: FilledButton.styleFrom(
          backgroundColor: MatCareTheme.primaryPink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          minimumSize: const Size(200, 50),
        ),
        icon: const Icon(Icons.arrow_back_rounded),
        label: const Text(
          'Back to Settings',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}

// ── Error ──────────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: 56),
      const Icon(
        Icons.error_outline_rounded,
        color: MatCareTheme.emergency,
        size: 44,
      ),
      const SizedBox(height: 16),
      Text(
        message,
        textAlign: TextAlign.center,
        style: MatCareTheme.bodyText.copyWith(color: Colors.white70),
      ),
      const SizedBox(height: 24),
      FilledButton.icon(
        onPressed: onRetry,
        style: FilledButton.styleFrom(
          backgroundColor: MatCareTheme.primaryPink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Try again'),
      ),
    ],
  );
}

// ── Error chip ─────────────────────────────────────────────────────────────────

class _ErrorChip extends StatelessWidget {
  const _ErrorChip({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: MatCareTheme.emergency.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: MatCareTheme.emergency.withValues(alpha: .3),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.error_outline,
          size: 18,
          color: MatCareTheme.emergency,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: MatCareTheme.emergency, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
