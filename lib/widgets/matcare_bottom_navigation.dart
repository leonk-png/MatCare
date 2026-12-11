import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Specification of a single navigation destination item in MatCare.
class MatCareNavItem {
  final String label;
  final IconData unselectedIcon;
  final IconData selectedIcon;
  final String semanticsLabel;
  final int? badgeCount;
  final bool hasBadge;

  const MatCareNavItem({
    required this.label,
    required this.unselectedIcon,
    required this.selectedIcon,
    required this.semanticsLabel,
    this.badgeCount,
    this.hasBadge = false,
  });
}

/// The modern, premium persistent bottom navigation bar for MatCare.
///
/// Features a persistent destination for every primary MatCare area.
/// - MatCare dark plum background `#1D0714` and `#3C2230` top border.
/// - MatCare primary pink `#E50063` for selected state; `#C9B4C0` for unselected.
/// - Fluid animated color/scale feedback with full accessibility touch targets (>= 48px).
/// - Device-safe layout respecting iPhone home indicators and Android navigation.
class MatCareBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<MatCareNavItem>? items;

  /// Default destinations matching the MatCare primary areas.
  static const List<MatCareNavItem> defaultDestinations = [
    MatCareNavItem(
      label: 'Home',
      unselectedIcon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      semanticsLabel: 'Home tab, maternal health dashboard',
    ),
    MatCareNavItem(
      label: 'Tracker',
      unselectedIcon: Icons.favorite_outline_rounded,
      selectedIcon: Icons.favorite_rounded,
      semanticsLabel: 'Tracker tab, pregnancy timeline and milestones',
    ),
    MatCareNavItem(
      label: 'Find Care',
      unselectedIcon: Icons.location_on_outlined,
      selectedIcon: Icons.location_on_rounded,
      semanticsLabel: 'Find Care tab, discover nearby maternal healthcare',
    ),
    MatCareNavItem(
      label: 'Health',
      unselectedIcon: Icons.health_and_safety_outlined,
      selectedIcon: Icons.health_and_safety_rounded,
      semanticsLabel: 'Health tab, personal wellbeing and health information',
    ),
    MatCareNavItem(
      label: 'AI Care',
      unselectedIcon: Icons.chat_bubble_outline_rounded,
      selectedIcon: Icons.chat_bubble_rounded,
      semanticsLabel: 'AI Care tab, AI pregnancy assistant',
    ),
  ];

  const MatCareBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.items,
  });

  static List<MatCareNavItem> localizedDestinations(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      MatCareNavItem(
        label: l10n.navHome,
        unselectedIcon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        semanticsLabel: l10n.text(
          'Home tab, maternal health dashboard',
          'Kichupo cha mwanzo, muhtasari wa afya ya mama',
        ),
      ),
      MatCareNavItem(
        label: l10n.navJourney,
        unselectedIcon: Icons.favorite_outline_rounded,
        selectedIcon: Icons.favorite_rounded,
        semanticsLabel: l10n.text(
          'Journey tab, pregnancy timeline and milestones',
          'Kichupo cha safari, ratiba na hatua za ujauzito',
        ),
      ),
      MatCareNavItem(
        label: l10n.navFindCare,
        unselectedIcon: Icons.location_on_outlined,
        selectedIcon: Icons.location_on_rounded,
        semanticsLabel: l10n.text(
          'Find Care tab, discover nearby maternal healthcare',
          'Kichupo cha kutafuta vituo vya afya vilivyo karibu',
        ),
      ),
      MatCareNavItem(
        label: l10n.navHealth,
        unselectedIcon: Icons.health_and_safety_outlined,
        selectedIcon: Icons.health_and_safety_rounded,
        semanticsLabel: l10n.text(
          'Health tab, personal wellbeing and health information',
          'Kichupo cha afya, ustawi na taarifa zako za afya',
        ),
      ),
      MatCareNavItem(
        label: l10n.navAiCare,
        unselectedIcon: Icons.chat_bubble_outline_rounded,
        selectedIcon: Icons.chat_bubble_rounded,
        semanticsLabel: l10n.text(
          'AI Care tab, AI pregnancy assistant',
          'Kichupo cha MatCare AI, msaidizi wa masuala ya ujauzito',
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final navItems = items ?? localizedDestinations(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    assert(navItems.length >= 2, 'MatCare requires at least two destinations.');

    return Container(
      decoration: BoxDecoration(
        color: isLight ? MatCareTheme.lightSurface : MatCareTheme.navBackground,
        border: Border(
          top: BorderSide(
            color: isLight ? MatCareTheme.lightBorder : MatCareTheme.navBorder,
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(navItems.length, (index) {
              final item = navItems[index];
              final isSelected = index == currentIndex;

              return Expanded(
                child: _NavBarItemWidget(
                  item: item,
                  isSelected: isSelected,
                  onTap: () => onTap(index),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavBarItemWidget extends StatelessWidget {
  final MatCareNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItemWidget({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? MatCareTheme.navSelected
        : Theme.of(context).brightness == Brightness.light
        ? MatCareTheme.lightSecondaryText
        : MatCareTheme.navUnselected;
    final icon = isSelected ? item.selectedIcon : item.unselectedIcon;

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.semanticsLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          splashColor: MatCareTheme.primaryPink.withValues(alpha: 0.12),
          highlightColor: MatCareTheme.primaryPink.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon with optional badge
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1.08 : 1.0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: Icon(icon, size: 23, color: color),
                    ),

                    // Notification Badge
                    if (item.badgeCount != null && item.badgeCount! > 0)
                      Positioned(
                        top: -3,
                        right: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: MatCareTheme.primaryPink,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 14,
                            minHeight: 14,
                          ),
                          child: Text(
                            item.badgeCount! > 99
                                ? '99+'
                                : item.badgeCount.toString(),
                            style: TextStyle(
                              color: MatCareTheme.onAccentColor(context),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else if (item.hasBadge)
                      Positioned(
                        top: -1,
                        right: -3,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: MatCareTheme.primaryPink,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 3),

                // Label
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    style: MatCareTheme.navLabel(isSelected: isSelected)
                        .copyWith(color: color),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
