import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/responsive.dart';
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
    final useRail = !Responsive.isMobile(context);
    final isExtendedRail = Responsive.isDesktop(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final destinations = MatCareBottomNavigation.localizedDestinations(context);

    final contentStack = Stack(
      children: [
        IndexedStack(index: _currentIndex, children: _screens),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: CookieConsentBanner(),
        ),
      ],
    );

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
        body: useRail
            ? Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: isLight
                          ? MatCareTheme.lightSurface
                          : MatCareTheme.navBackground,
                      border: Border(
                        right: BorderSide(
                          color: isLight
                              ? MatCareTheme.lightBorder
                              : MatCareTheme.navBorder,
                        ),
                      ),
                    ),
                    child: SafeArea(
                      right: false,
                      child: NavigationRail(
                        backgroundColor: Colors.transparent,
                        extended: isExtendedRail,
                        selectedIndex: _currentIndex,
                        onDestinationSelected: _onTabSelected,
                        indicatorColor: MatCareTheme.primaryPink.withValues(
                          alpha: 0.16,
                        ),
                        selectedIconTheme: const IconThemeData(
                          color: MatCareTheme.navSelected,
                          size: 24,
                        ),
                        unselectedIconTheme: IconThemeData(
                          color: isLight
                              ? MatCareTheme.lightSecondaryText
                              : MatCareTheme.navUnselected,
                          size: 23,
                        ),
                        selectedLabelTextStyle: const TextStyle(
                          color: MatCareTheme.navSelected,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        unselectedLabelTextStyle: TextStyle(
                          color: isLight
                              ? MatCareTheme.lightSecondaryText
                              : MatCareTheme.navUnselected,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 12,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: MatCareTheme.primaryPink.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  color: MatCareTheme.primaryPink,
                                  size: 20,
                                ),
                              ),
                              if (isExtendedRail) ...[
                                const SizedBox(width: 10),
                                Text(
                                  'MatCare',
                                  style: TextStyle(
                                    color: MatCareTheme.textColor(context),
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        destinations: [
                          for (final item in destinations)
                            NavigationRailDestination(
                              icon: Icon(item.unselectedIcon),
                              selectedIcon: Icon(item.selectedIcon),
                              label: Text(item.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: contentStack),
                ],
              )
            : contentStack,
        bottomNavigationBar: useRail
            ? null
            : MatCareBottomNavigation(
                currentIndex: _currentIndex,
                onTap: _onTabSelected,
              ),
      ),
    );
  }
}
