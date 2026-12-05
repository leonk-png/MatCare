import 'package:flutter/material.dart';

/// Device width classes aligned with MatCare's responsive breakpoints:
/// - Small mobile: 320px - 375px
/// - Standard mobile: 376px - 480px
/// - Large mobile: 481px - 767px
/// - Tablet: 768px - 1024px
/// - Laptop: 1025px - 1440px
/// - Large desktop: 1441px+
enum ScreenSizeClass {
  smallMobile,
  standardMobile,
  largeMobile,
  tablet,
  laptop,
  largeDesktop,
}

/// Centralized responsive layout helpers for MatCare.
class Responsive {
  Responsive._();

  static const double smallMobileMax = 375;
  static const double standardMobileMax = 480;
  static const double largeMobileMax = 767;
  static const double tabletMax = 1024;
  static const double laptopMax = 1440;

  static ScreenSizeClass ofWidth(double width) {
    if (width <= smallMobileMax) return ScreenSizeClass.smallMobile;
    if (width <= standardMobileMax) return ScreenSizeClass.standardMobile;
    if (width <= largeMobileMax) return ScreenSizeClass.largeMobile;
    if (width <= tabletMax) return ScreenSizeClass.tablet;
    if (width <= laptopMax) return ScreenSizeClass.laptop;
    return ScreenSizeClass.largeDesktop;
  }

  static ScreenSizeClass of(BuildContext context) =>
      ofWidth(MediaQuery.sizeOf(context).width);

  static bool isSmallMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= smallMobileMax;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= largeMobileMax;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w > largeMobileMax && w <= tabletMax;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width > tabletMax;

  /// Horizontal page padding scaled to the current viewport width.
  static double pagePadding(BuildContext context) {
    return switch (of(context)) {
      ScreenSizeClass.smallMobile => 14,
      ScreenSizeClass.standardMobile => 16,
      ScreenSizeClass.largeMobile => 20,
      ScreenSizeClass.tablet => 24,
      ScreenSizeClass.laptop => 32,
      ScreenSizeClass.largeDesktop => 36,
    };
  }

  /// Maximum readable content width on wider screens.
  static double maxContentWidth(BuildContext context, {double? desktopMax}) {
    return switch (of(context)) {
      ScreenSizeClass.smallMobile ||
      ScreenSizeClass.standardMobile ||
      ScreenSizeClass.largeMobile => double.infinity,
      ScreenSizeClass.tablet => 720,
      ScreenSizeClass.laptop => desktopMax ?? 960,
      ScreenSizeClass.largeDesktop => desktopMax ?? 1120,
    };
  }

  /// Number of grid columns for card grids based on available width.
  static int columnsForWidth(
    double width, {
    int smallMobile = 1,
    int mobile = 2,
    int largeMobile = 2,
    int tablet = 3,
    int desktop = 4,
  }) {
    if (width < 340) return smallMobile;
    if (width <= standardMobileMax) return mobile;
    if (width <= largeMobileMax) return largeMobile;
    if (width <= tabletMax) return tablet;
    return desktop;
  }
}

/// Centers [child] and constrains its maximum width on tablet/desktop viewports
/// while remaining full-width on mobile devices.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final resolvedMax =
        maxWidth ?? Responsive.maxContentWidth(context);
    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    if (resolvedMax == double.infinity) {
      return content;
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: resolvedMax),
        child: content,
      ),
    );
  }
}
