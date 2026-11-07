import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// MatCare centralized brand design system.
/// All colors, gradients, typography, and component styles live here.
class MatCareTheme {
  MatCareTheme._();

  static bool _lightMode = false;

  /// Called by the app-level theme controller before rebuilding the widget tree.
  static void setLightMode(bool enabled) => _lightMode = enabled;

  // ──────────────────────────── Colors ──────────────────────────────

  static const Color primaryPink = Color(0xFFE50063);
  static const Color blushPink = Color(0xFFFFB3D1);
  static const Color accentBlush = blushPink;

  /// Deep plum — used as primary background.
  static Color get background =>
      _lightMode ? const Color(0xFFF8F5FC) : const Color(0xFF1D0714);

  /// Slightly darker variant for gradients.
  static Color get backgroundDark =>
      _lightMode ? const Color(0xFFEFEAF7) : const Color(0xFF160610);

  /// Input / chip surface.
  static Color get inputSurface =>
      _lightMode ? const Color(0xFFFFFFFF) : const Color(0xFF321C29);
  static Color get cardSurface => inputSurface;
  static Color get tintedSurface =>
      _lightMode ? const Color(0xFFF0E8FA) : const Color(0xFF3A2030);
  static Color get lavenderAccent =>
      _lightMode ? const Color(0xFFD9C8F0) : const Color(0xFF3B2A52);

  /// Border on inputs and chips.
  static Color get border =>
      _lightMode ? const Color(0xFFDED4EA) : const Color(0xFF5B394A);

  /// Status accents
  static Color get success =>
      _lightMode ? const Color(0xFF2B8F6B) : const Color(0xFF4EBA87);
  static Color get successText =>
      _lightMode ? const Color(0xFF1F6F4D) : success;
  static Color get warning =>
      _lightMode ? const Color(0xFFB5700F) : const Color(0xFFE29547);
  static Color get emergency =>
      _lightMode ? const Color(0xFFD0303C) : const Color(0xFFFF4F5B);
  static Color get inputError =>
      _lightMode ? const Color(0xFFD0305A) : const Color(0xFFFF4F7B);
  static Color get errorText =>
      _lightMode ? const Color(0xFFD0305A) : const Color(0xFFFF6E8E);

  /// Selected / active border.
  static const Color selectedBorder = primaryPink;

  static const Color white = Color(0xFFFFFFFF);
  static Color get mainText =>
      _lightMode ? const Color(0xFF1E1330) : const Color(0xFFFFFFFF);
  static Color get secondaryText =>
      _lightMode ? const Color(0xFF5E5373) : const Color(0xFFC9B4C0);
  static Color get hintColor =>
      _lightMode ? const Color(0xFF9A90AB) : const Color(0xFF7A5A68);
  static Color get accentHeadline =>
      _lightMode ? const Color(0xFF6E2A86) : blushPink;
  static Color get labelText => primaryPink;

  /// Muted disabled button background.
  static Color get buttonDisabled =>
      _lightMode ? const Color(0xFFE4DCEF) : const Color(0xFF6B1A42);
  static Color get disabledText =>
      _lightMode ? const Color(0xFFA99FBA) : const Color(0xFFB06080);

  /// Progress track (unfilled).
  static Color get progressTrack =>
      _lightMode ? const Color(0xFFE6DDF2) : const Color(0xFF3D1F2F);

  static const Color transparent = Color(0x00000000);

  // Bottom navigation tokens
  static Color get navBackground => background;
  static Color get navBackgroundDark => backgroundDark;
  static const Color navSelected = primaryPink; // #E50063
  static Color get navUnselected => secondaryText;
  static Color get navBorder =>
      _lightMode ? const Color(0xFFE4DBEF) : const Color(0xFF3C2230);

  // Onboarding splash indicators (keep compatible with OnboardingScreen).
  static Color get indicatorInactive =>
      _lightMode ? const Color(0x336E2A86) : const Color(0x66FFFFFF);
  static const Color indicatorActive = primaryPink;

  // ──────────────────────────── Gradients ──────────────────────────────

  /// Background gradient used on all onboarding and auth screens.
  static LinearGradient get screenGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: _lightMode
        ? const [Color(0xFFF8F5FC), Color(0xFFF1EAF8)]
        : const [Color(0xFF2A0D1E), Color(0xFF1D0714)],
    stops: const [0.0, 0.45],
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
  static TextStyle headlineWhite({double fontSize = 36}) =>
      GoogleFonts.playfairDisplay(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: mainText,
        height: 1.15,
      );

  /// Serif headline — italic blush-pink second line.
  static TextStyle headlineAccent({double fontSize = 36}) =>
      GoogleFonts.playfairDisplay(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        fontStyle: FontStyle.italic,
        color: accentHeadline,
        height: 1.15,
      );

  /// Small uppercase pink label above form fields.
  static TextStyle get fieldLabel => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: labelText,
    letterSpacing: 1.2,
  );

  /// Clean sans-serif body.
  static TextStyle get bodyText => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: secondaryText,
    height: 1.55,
  );

  static TextStyle get bodySecondary => bodyText;

  static TextStyle get captionText => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: secondaryText,
    height: 1.4,
  );

  /// Input text style.
  static TextStyle get inputText => GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: mainText,
  );

  /// Input hint / placeholder style.
  static TextStyle get hintText => GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: hintColor,
  );

  /// Button label.
  static TextStyle get buttonLabel => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: white,
    letterSpacing: 0.3,
  );

  /// Footer regular text.
  static TextStyle get footerText => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: secondaryText,
  );

  /// Footer bold link text.
  static TextStyle get footerLink => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: primaryPink,
  );

  /// Step counter text in header.
  static TextStyle get stepCounter => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: secondaryText,
  );

  /// Skip action text in header.
  static TextStyle get skipText => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: primaryPink,
  );

  /// Chip label style.
  static TextStyle get chipLabel => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: mainText,
  );

  /// Notification tile label.
  static TextStyle get tileLabel => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: mainText,
  );

  /// Bottom navigation label style.
  static TextStyle navLabel({required bool isSelected}) => GoogleFonts.inter(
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
    Widget? suffix,
    Widget? prefix,
  }) => InputDecoration(
    hintText: hint,
    hintStyle: hintText,
    filled: true,
    fillColor: inputSurface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: const BorderSide(color: primaryPink, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: inputError),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: inputError, width: 1.5),
    ),
    errorStyle: GoogleFonts.inter(
      fontSize: 12,
      color: errorText,
      fontWeight: FontWeight.w500,
    ),
    errorMaxLines: 2,
    suffixIcon: suffix,
    prefixIcon: prefix,
  );

  // ──────────────────────────── MaterialTheme ──────────────────────────────

  static ThemeData buildTheme(Brightness brightness) {
    final light = brightness == Brightness.light;
    final previousLightMode = _lightMode;
    _lightMode = light;
    final base = light ? ThemeData.light() : ThemeData.dark();
    final error = OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: inputError),
    );
    final result = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: light
          ? ColorScheme.light(
              primary: primaryPink,
              surface: inputSurface,
              onSurface: mainText,
              error: inputError,
            )
          : ColorScheme.dark(
              primary: primaryPink,
              surface: background,
              onSurface: mainText,
              error: inputError,
            ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: mainText,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputSurface,
        hintStyle: hintText,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: primaryPink, width: 1.5),
        ),
        errorBorder: error,
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: inputError, width: 1.5),
        ),
        errorStyle: GoogleFonts.inter(
          fontSize: 12,
          color: errorText,
          fontWeight: FontWeight.w500,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPink,
          foregroundColor: white,
          disabledBackgroundColor: buttonDisabled,
          disabledForegroundColor: disabledText,
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
          minimumSize: const Size.fromHeight(52),
          textStyle: buttonLabel,
        ),
      ),
    );
    _lightMode = previousLightMode;
    return result;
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
