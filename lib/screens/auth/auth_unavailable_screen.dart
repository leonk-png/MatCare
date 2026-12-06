import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

/// Shown when a build does not have a supported, configured account provider.
class AuthUnavailableScreen extends StatelessWidget {
  const AuthUnavailableScreen({super.key, this.title, this.message});

  final String? title;
  final String? message;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MatCareTheme.background,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.pagePadding(context)),
          child: ResponsiveContent(
            maxWidth: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 44,
                color: MatCareTheme.primaryPink,
              ),
              const SizedBox(height: 18),
              Text(
                title ?? 'Account access is unavailable',
                textAlign: TextAlign.center,
                style: MatCareTheme.headlineWhite(fontSize: 24),
              ),
              const SizedBox(height: 10),
              Text(
                message ?? 'You can still use MatCare’s on-device pregnancy and health tools. Account-linked features need a supported sign-in service.',
                textAlign: TextAlign.center,
                style: MatCareTheme.bodyText,
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/health-onboarding', (_) => false),
                child: const Text('Continue with on-device setup'),
              ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
