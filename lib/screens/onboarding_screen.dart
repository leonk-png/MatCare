import 'package:flutter/material.dart';

import '../services/clerk_auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/onboarding_indicator.dart';
import '../widgets/onboarding_page_content.dart';

/// Full-screen MatCare onboarding experience.
/// Three pages share a single background photograph + gradient overlay.
/// Navigation is controlled by [PageController] with synchronized indicators.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pageController;
  int _currentPage = 0;

  static const int _pageCount = 3;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ─── Navigation helpers ───────────────────────────────────────────────────

  void _animateToPage(int page) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onPrimaryAction() {
    if (_currentPage == _pageCount - 1) {
      if (ClerkAuthService.isSignUpAvailable) {
        Navigator.of(context).pushReplacementNamed('/register');
      } else {
        Navigator.of(context).pushReplacementNamed('/health-onboarding');
      }
    } else if (_currentPage < _pageCount - 1) {
      _animateToPage(_currentPage + 1);
    }
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.deepPlum,
      body: Stack(
        children: [
          // ── Layer 1: Full-screen background photograph ─────────────
          Positioned.fill(
            child: Image.asset(
              'onboarding-background.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              semanticLabel: 'Pregnant woman at sunset',
              errorBuilder: (context, error, stackTrace) =>
                  ColoredBox(color: AppTheme.deepPlum),
            ),
          ),

          // ── Layer 2: Gradient overlay ──────────────────────────────
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.backgroundOverlay,
              ),
            ),
          ),

          // ── Layer 3: PageView (horizontal swipe) ───────────────────
          PageView.builder(
            controller: _pageController,
            itemCount: _pageCount,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) =>
                const SizedBox.expand(), // Pages share the same background
          ),

          // ── Layer 4: Fixed content (logo + indicators + text) ──────
          SafeArea(
            child: ResponsiveContent(
              maxWidth: 560,
              child: Column(
                children: [
                  // Header bar with Logo
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.pagePadding(context),
                      vertical: 8.0,
                    ),
                    child: Center(child: _MatCareLogo()),
                  ),

                  // Flexible spacer — pushes content to bottom
                  const Spacer(),

                  // Indicators + content in bottom section
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.pagePadding(context),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Pagination indicators
                        OnboardingIndicator(
                          pageCount: _pageCount,
                          currentPage: _currentPage,
                        ),
                        SizedBox(
                          height: Responsive.isSmallMobile(context) ? 14 : 20,
                        ),

                        // Animated page content transition
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          switchInCurve: Curves.easeIn,
                          switchOutCurve: Curves.easeOut,
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: child,
                            );
                          },
                          child: OnboardingPageContent(
                            key: ValueKey<int>(_currentPage),
                            data: kOnboardingPages[_currentPage],
                            pageIndex: _currentPage,
                            totalPages: _pageCount,
                            onPrimaryAction: _onPrimaryAction,
                            onSignIn: ClerkAuthService.isAvailable
                                ? () =>
                                      Navigator.of(context).pushNamed('/login')
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bottom safe-area padding
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

/// MatCare logo badge positioned near the top of every onboarding page.
class _MatCareLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final logoSize = (MediaQuery.sizeOf(context).shortestSide * 0.32)
        .clamp(96.0, 200.0);
    return Column(
      children: [
        Image.asset(
          'logo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          semanticLabel: 'MatCare logo',
          errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.favorite_rounded, size: 64, color: Colors.white),
        ),
      ],
    );
  }
}
