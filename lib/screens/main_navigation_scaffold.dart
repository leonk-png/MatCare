import 'package:flutter/material.dart';

import '../widgets/matcare_bottom_navigation.dart';
import '../widgets/cookie_consent_banner.dart';
import 'home_screen.dart';
import 'journey_screen.dart';
import 'find_care_screen.dart';
import 'health_screen.dart';
import 'ai_care_screen.dart';
import 'calorie_scanner_screen.dart';

/// The persistent main application scaffold with [MatCareBottomNavigation].
///
/// Houses five tabs using [IndexedStack] to preserve screen state:
/// 0: Home (Maternal dashboard)
/// 1: Journey (Pregnancy timeline, kick counter, milestones)
/// 2: Find Care (Healthcare discovery — exact center)
/// 3: Health (personal wellbeing hub)
/// 4: AI Care (AI Pregnancy Assistant)
class MainNavigationScaffold extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScaffold({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScaffold> createState() => _MainNavigationScaffoldState();
}

class _MainNavigationScaffoldState extends State<MainNavigationScaffold> {
  late int _currentIndex;

  late final List<Widget> _screens = [
    HomeScreen(onNavigateTab: _onTabSelected),
    TrackerScreen(
      onOpenCareTool: (tool) {
        if (tool == 'Calorie Scanner') {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CalorieScannerScreen()),
          );
        } else {
          _onTabSelected(tool == 'AI Care' ? 4 : 3);
        }
      },
      onOpenFindCare: () => _onTabSelected(2),
    ),
    const FindCareScreen(),
    HealthScreen(onNavigateTab: _onTabSelected),
    const AiCareScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
  }

  void _onTabSelected(int index) {
    if (index < 0 || index >= _screens.length) return;
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          // If on non-home tab, back button returns to Home first
          setState(() {
            _currentIndex = 0;
          });
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            IndexedStack(index: _currentIndex, children: _screens),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: CookieConsentBanner(),
            ),
          ],
        ),
        bottomNavigationBar: MatCareBottomNavigation(
          currentIndex: _currentIndex,
          onTap: _onTabSelected,
        ),
      ),
    );
  }
}
