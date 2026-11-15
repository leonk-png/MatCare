import 'package:flutter/material.dart';

/// MatCare centralized brand design system.
/// All colors, gradients, typography, and component styles live here.
class MatCareTheme {
  MatCareTheme._();

  static bool isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;
  static Color pageColor(BuildContext context) =>
      isLight(context) ? lightBackground : background;
  static Color surfaceColor(BuildContext context) =>
      isLight(context) ? lightSurface : inputSurface;
  static Color secondarySurfaceColor(BuildContext context) =>
      isLight(context) ? lightSecondarySurface : tintedSurface;
  static Color borderColor(BuildContext context) =>
      isLight(context) ? lightBorder : border;
  static Color textColor(BuildContext context) =>
      isLight(context) ? lightText : mainText;
  static Color mutedColor(BuildContext context) =>
      isLight(context) ? lightSecondaryText : secondaryText;
  static Color subtleTextColor(BuildContext context) =>
      isLight(context) ? lightMutedText : hintColor;
  static Color successColor(BuildContext context) =>
      isLight(context) ? const Color(0xFF16A36A) : successText;
  static Color errorColor(BuildContext context) =>
      isLight(context) ? const Color(0xFFE11D48) : errorText;

  // ──────────────────────────── Colors ──────────────────────────────

  static const Color primaryPink = Color(0xFFE90065);
  static const Color primaryDark = Color(0xFFC90055);
  static const Color blushPink = Color(0xFFFFB6D9);
  static const Color accentBlush = blushPink;

  /// Deep plum — used as primary background.
  static const Color background = Color(0xFF1D0714);

  /// Slightly darker variant for gradients.
  static const Color backgroundDark = Color(0xFF160610);

  /// Input / chip surface.
  static const Color inputSurface = Color(0xFF321C29);
  static const Color cardSurface = inputSurface;
  static const Color tintedSurface = Color(0xFF3A2030);
  static const Color lavenderAccent = blushPink;

  /// Border on inputs and chips.
  static const Color border = Color(0xFF5B394A);

  /// Status accents
  static const Color success = Color(0xFF4EBA87);
  static const Color successText = success;
  static const Color warning = Color(0xFFE29547);
  static const Color emergency = Color(0xFFFF4F5B);
  static const Color emergencyButton = Color(0xFFB4232F);
  static const Color inputError = Color(0xFFFF4F7B);
  static const Color errorText = Color(0xFFFF6E8E);

  /// Selected / active border.
  static const Color selectedBorder = primaryPink;

  static const Color white = Color(0xFFFFFFFF);
  static const Color mainText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFC9B4C0);
  static const Color lightBackground = Color(0xFFFFFAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSecondarySurface = Color(0xFFFFF5F9);
  static const Color lightBorder = Color(0xFFF2DCE8);
  static const Color lightText = Color(0xFF171526);
  static const Color lightSecondaryText = Color(0xFF777386);
  static const Color lightMutedText = Color(0xFFA39CAB);
  static const Color hintColor = Color(0xFF7A5A68);
  static const Color accentHeadline = blushPink;
  static const Color labelText = primaryPink;

  /// Muted disabled button background.
  static const Color buttonDisabled = Color(0xFF6B1A42);
  static const Color disabledText = Color(0xFFB06080);

  /// Progress track (unfilled).
  static const Color progressTrack = Color(0xFF3D1F2F);

  static const Color transparent = Color(0x00000000);

  // Bottom navigation tokens
  static const Color navBackground = background;
  static const Color navBackgroundDark = backgroundDark;
  static const Color navSelected = primaryPink; // #E50063
  static const Color navUnselected = secondaryText;
  static const Color navBorder = Color(0xFF3C2230);

  // Onboarding splash indicators (keep compatible with OnboardingScreen).
  static const Color indicatorInactive = Color(0x66FFFFFF);
  static const Color indicatorActive = primaryPink;

  // ──────────────────────────── Gradients ──────────────────────────────

  /// Background gradient used on all onboarding and auth screens.
  static const LinearGradient screenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2A0D1E), Color(0xFF1D0714)],
    stops: [0.0, 0.45],
  );

  static LinearGradient get subtleBackgroundGradient => screenGradient;

  /// Original onboarding (photo-background) gradient overlay.
  static const LinearGradient backgroundOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x00000000),
      Color(0x18000000),
      Color(0xB8210B19),
      Color(0xF5210B19),
    ],
    stops: [0.0, 0.40, 0.72, 1.0],
  );

  // ──────────────────────────── Typography ──────────────────────────────

  /// Serif headline — white first line.
  static TextStyle headlineWhite({double fontSize = 36}) => TextStyle(
    fontFamily: 'serif',
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    color: mainText,
    height: 1.15,
  );

  /// Serif headline — italic blush-pink second line.
  static TextStyle headlineAccent({double fontSize = 36}) => TextStyle(
    fontFamily: 'serif',
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    fontStyle: FontStyle.italic,
    color: accentHeadline,
    height: 1.15,
  );

  /// Small uppercase pink label above form fields.
  static TextStyle get fieldLabel =>
      const TextStyle(fontFamily: 'sans-serif').copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: accentHeadline,
        letterSpacing: 1.2,
      );

  /// Clean sans-serif body.
  static TextStyle get bodyText => const TextStyle(fontFamily: 'sans-serif')
      .copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: secondaryText,
        height: 1.55,
      );

  static TextStyle get bodySecondary => bodyText;

  static TextStyle get captionText => const TextStyle(fontFamily: 'sans-serif')
      .copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondaryText,
        height: 1.4,
      );

  /// Input text style.
  static TextStyle get inputText =>
      const TextStyle(fontFamily: 'sans-serif')
          .copyWith(fontSize: 15, fontWeight: FontWeight.w400, color: mainText);

  /// Input hint / placeholder style.
  static TextStyle get hintText =>
      const TextStyle(fontFamily: 'sans-serif').copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: const Color.fromARGB(255, 220, 13, 103),
      );

  /// Button label.
  static TextStyle get buttonLabel => const TextStyle(fontFamily: 'sans-serif')
      .copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: white,
        letterSpacing: 0.3,
      );

  /// Footer regular text.
  static TextStyle get footerText => const TextStyle(
    fontFamily: 'sans-serif',
  ).copyWith(fontSize: 13, fontWeight: FontWeight.w400, color: secondaryText);

  /// Footer bold link text.
  static TextStyle get footerLink => const TextStyle(fontFamily: 'sans-serif')
      .copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: primaryPink);

  /// Step counter text in header.
  static TextStyle get stepCounter => const TextStyle(
    fontFamily: 'sans-serif',
  ).copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: secondaryText);

  /// Skip action text in header.
  static TextStyle get skipText => const TextStyle(fontFamily: 'sans-serif')
      .copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: primaryPink);

  /// Chip label style.
  static TextStyle get chipLabel =>
      const TextStyle(fontFamily: 'sans-serif')
          .copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: mainText);

  /// Notification tile label.
  static TextStyle get tileLabel =>
      const TextStyle(fontFamily: 'sans-serif')
          .copyWith(fontSize: 14, fontWeight: FontWeight.w500, color: mainText);

  /// Bottom navigation label style.
  static TextStyle navLabel({required bool isSelected}) =>
      const TextStyle(fontFamily: 'sans-serif').copyWith(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        color: isSelected ? primaryPink : secondaryText,
        letterSpacing: 0.2,
      );

  // ──────────────────────────── Shapes ──────────────────────────────

  static const BorderRadius inputRadius = BorderRadius.all(Radius.circular(12));
  static const BorderRadius chipRadius = BorderRadius.all(Radius.circular(24));
  static const BorderRadius buttonRadius = BorderRadius.all(
    Radius.circular(14),
  );
  static const BorderRadius tileRadius = BorderRadius.all(Radius.circular(12));

  // ──────────────────────────── InputDecoration ──────────────────────────────

  static InputDecoration inputDecoration({
    required String hint,
    BuildContext? context,
    Widget? suffix,
    Widget? prefix,
  }) => InputDecoration(
    hintText: hint,
    hintStyle: context == null
        ? hintText
        : TextStyle(color: subtleTextColor(context)),
    filled: true,
    fillColor: context == null ? inputSurface : secondarySurfaceColor(context),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(
        color: context == null ? border : borderColor(context),
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(
        color: context == null ? border : borderColor(context),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: const BorderSide(color: primaryPink, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(
        color: context == null ? inputError : errorColor(context),
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(
        color: context == null ? inputError : errorColor(context),
        width: 1.5,
      ),
    ),
    errorStyle: const TextStyle(fontFamily: 'sans-serif').copyWith(
      fontSize: 12,
      color: context == null ? errorText : errorColor(context),
      fontWeight: FontWeight.w500,
    ),
    errorMaxLines: 2,
    suffixIcon: suffix,
    prefixIcon: prefix,
  );

  // ──────────────────────────── MaterialTheme ──────────────────────────────

  static ThemeData buildTheme([Brightness brightness = Brightness.dark]) {
    final light = brightness == Brightness.light;
    final base = light ? ThemeData.light() : ThemeData.dark();
    final bg = light ? lightBackground : background;
    final surface = light ? lightSurface : inputSurface;
    final fg = light ? lightText : mainText;
    final subdued = light ? lightSecondaryText : secondaryText;
    final line = light ? lightBorder : border;
    final scheme = light
        ? const ColorScheme.light(
            primary: primaryPink,
            onPrimary: white,
            secondary: primaryDark,
            surface: lightSurface,
            onSurface: lightText,
            error: Color(0xFFE11D48),
          )
        : const ColorScheme.dark(
            primary: primaryPink,
            onPrimary: white,
            secondary: blushPink,
            surface: background,
            onSurface: mainText,
            error: inputError,
          );
    final error = OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(
        color: light ? const Color(0xFFE11D48) : inputError,
      ),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      colorScheme: scheme,
      canvasColor: surface,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: fg,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: fg,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: TextStyle(color: subdued),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerTheme: DividerThemeData(color: line),
      textTheme: base.textTheme.apply(
        fontFamily: 'sans-serif',
        bodyColor: fg,
        displayColor: fg,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: light ? lightSecondarySurface : inputSurface,
        hintStyle: TextStyle(color: light ? lightMutedText : secondaryText),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: primaryPink, width: 1.5),
        ),
        errorBorder: error,
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(
            color: light ? const Color(0xFFE11D48) : inputError,
            width: 1.5,
          ),
        ),
        errorStyle: const TextStyle(
          fontFamily: 'sans-serif',
        ).copyWith(fontSize: 12, color: errorText, fontWeight: FontWeight.w500),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPink,
          foregroundColor: white,
          disabledBackgroundColor: light ? lightBorder : buttonDisabled,
          disabledForegroundColor: light ? lightMutedText : disabledText,
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
          minimumSize: const Size.fromHeight(52),
          textStyle: buttonLabel,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryPink,
          foregroundColor: white,
          shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primaryPink),
      ),
    );
  }

  static ThemeData get theme => buildTheme(Brightness.dark);
  static ThemeData get themeData => theme;
  static ThemeData get lightTheme => buildTheme(Brightness.light);
}

/// Keep backward-compatible alias used by existing files.
class AppTheme {
  AppTheme._();

  static const Color primaryPink = MatCareTheme.primaryPink;
  static const Color blushPink = MatCareTheme.blushPink;
  static Color get deepPlum => MatCareTheme.background;
  static Color get secondaryText => MatCareTheme.secondaryText;
  static const Color white = MatCareTheme.white;
  static const Color transparent = MatCareTheme.transparent;
  static Color get indicatorInactive => MatCareTheme.indicatorInactive;
  static const Color indicatorActive = MatCareTheme.indicatorActive;
  static const LinearGradient backgroundOverlay =
      MatCareTheme.backgroundOverlay;

  static TextStyle get headlineWhite => MatCareTheme.headlineWhite();
  static TextStyle get headlineAccent => MatCareTheme.headlineAccent();
  static TextStyle get bodyText => MatCareTheme.bodyText;
  static TextStyle get buttonLabel => MatCareTheme.buttonLabel;
  static TextStyle get footerText => MatCareTheme.footerText;
  static TextStyle get footerLink => MatCareTheme.footerLink;
  static ThemeData get theme => MatCareTheme.theme;
}
