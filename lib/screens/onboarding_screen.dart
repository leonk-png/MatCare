import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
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
      // Navigate to Sign Up screen on last page
      Navigator.of(context).pushReplacementNamed('/register');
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  children: [
                    // Header bar with Logo and quick Skip/Sign-in action
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 8.0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SizedBox(width: 60), // Balance the row
                          _MatCareLogo(),
                          TextButton(
                            onPressed: () =>
                                Navigator.of(context).pushNamed('/login'),
                            style: TextButton.styleFrom(
                              foregroundColor: MatCareTheme.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(
                              'Sign in',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Flexible spacer — pushes content to bottom
                    const Spacer(),

                    // Indicators + content in bottom section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Pagination indicators
                          OnboardingIndicator(
                            pageCount: _pageCount,
                            currentPage: _currentPage,
                          ),
                          const SizedBox(height: 20),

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
                              onSignIn: () =>
                                  Navigator.of(context).pushNamed('/login'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Bottom safe-area padding
                    const SizedBox(height: 16),
                  ],
                );
              },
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
    return Column(
      children: [
        Image.asset(
          'logo.png',
          width: 200,
          height: 200,
          fit: BoxFit.contain,
          semanticLabel: 'MatCare logo',
          errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.favorite_rounded, size: 64, color: Colors.white),
        ),
      ],
    );
  }
}
