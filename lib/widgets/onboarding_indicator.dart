import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Animated horizontal pagination indicator.
/// Active page shows a wide pink pill; inactive pages show small white dots.
class OnboardingIndicator extends StatelessWidget {
  final int pageCount;
  final int currentPage;

  const OnboardingIndicator({
    super.key,
    required this.pageCount,
    required this.currentPage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(pageCount, (index) {
        final bool isActive = index == currentPage;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInOut,
            width: isActive ? 28.0 : 8.0,
            height: 8.0,
            decoration: BoxDecoration(
              color: isActive
                  ? AppTheme.indicatorActive
                  : AppTheme.indicatorInactive,
              borderRadius: BorderRadius.circular(4.0),
            ),
          ),
        );
      }),
    );
  }
}
