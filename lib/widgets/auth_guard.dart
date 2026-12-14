import 'package:flutter/material.dart';

import '../services/clerk_auth_service.dart';
import '../services/auth_notifier.dart';
import '../services/partner_role_controller.dart';
import '../theme/app_theme.dart';

/// Protects routes that require authentication.
///
/// If the user is unauthenticated, redirects to `/login` and passes
/// the intended [routeName] in route arguments so the user can be returned
/// to their destination after authenticating.
class AuthGuard extends StatefulWidget {
  final Widget child;
  final String routeName;

  const AuthGuard({super.key, required this.child, required this.routeName});

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  bool _checking = true;
  bool _authenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    // If Clerk is not available for this platform/target, allow local fallback.
    if (!ClerkAuthService.isAvailable) {
      if (mounted) {
        setState(() {
          _checking = false;
          _authenticated = true;
        });
      }
      return;
    }

    try {
      await AuthNotifier.instance.initialize();
      final user = AuthNotifier.instance.user;
      if (!mounted) return;
      if (user != null) {
        setState(() {
          _checking = false;
          _authenticated = true;
        });
      } else {
        setState(() {
          _checking = false;
          _authenticated = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            final loginRoute = widget.routeName.startsWith('/partner')
                ? '/partner-login'
                : '/login';
            Navigator.of(context).pushReplacementNamed(
              loginRoute,
              arguments: {'redirectTo': widget.routeName},
            );
          }
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _authenticated = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed(
            '/login',
            arguments: {'redirectTo': widget.routeName},
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return Scaffold(
        backgroundColor: MatCareTheme.pageColor(context),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'logo.png',
                width: 96,
                height: 96,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.favorite_rounded,
                  color: MatCareTheme.primaryPink,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: MatCareTheme.primaryPink,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!_authenticated) {
      return Scaffold(
        backgroundColor: MatCareTheme.pageColor(context),
        body: const Center(
          child: CircularProgressIndicator(color: MatCareTheme.primaryPink),
        ),
      );
    }

    return widget.child;
  }
}

/// Prevents authenticated users from seeing login or registration screens.
///
/// If a user is already signed in, immediately redirects them to their
/// intended destination or `/home`.
class GuestGuard extends StatefulWidget {
  final Widget child;

  const GuestGuard({super.key, required this.child});

  @override
  State<GuestGuard> createState() => _GuestGuardState();
}

class _GuestGuardState extends State<GuestGuard> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkGuest();
  }

  Future<void> _checkGuest() async {
    if (!ClerkAuthService.isAvailable) {
      if (mounted) setState(() => _checking = false);
      return;
    }

    try {
      await AuthNotifier.instance.initialize();
      final user = AuthNotifier.instance.user;
      if (!mounted) return;
      if (user != null) {
        final args = ModalRoute.of(context)?.settings.arguments;
        final redirectTo = (args is Map<String, dynamic>)
            ? args['redirectTo'] as String?
            : null;
        final target = (redirectTo != null && redirectTo.isNotEmpty)
            ? redirectTo
            : (matCareRoleController.isPartner ? '/partner-dashboard' : '/home');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context).pushReplacementNamed(target);
          }
        });
      } else {
        setState(() => _checking = false);
      }
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return Scaffold(
        backgroundColor: MatCareTheme.pageColor(context),
        body: const Center(
          child: CircularProgressIndicator(color: MatCareTheme.primaryPink),
        ),
      );
    }
    return widget.child;
  }
}
