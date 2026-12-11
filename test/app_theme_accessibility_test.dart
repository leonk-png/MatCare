import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/theme/app_theme.dart';

double _contrast(Color foreground, Color background) {
  double luminance(Color color) {
    double channel(double normalized) {
      return normalized <= 0.04045
          ? normalized / 12.92
          : math.pow((normalized + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }

  final first = luminance(foreground);
  final second = luminance(background);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('MatCare theme contrast', () {
    final light = MatCareTheme.lightTheme;
    final dark = MatCareTheme.theme;

    test('light body, hint, error, action, and field colors are readable', () {
      expect(light.brightness, Brightness.light);
      expect(light.textTheme.bodyMedium?.color, MatCareTheme.lightText);
      expect(
        _contrast(
          light.inputDecorationTheme.hintStyle!.color!,
          MatCareTheme.lightSecondarySurface,
        ),
        greaterThanOrEqualTo(4.5),
      );

      final inputBorder =
          light.inputDecorationTheme.enabledBorder! as OutlineInputBorder;
      expect(
        _contrast(inputBorder.borderSide.color, MatCareTheme.lightSurface),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(
          inputBorder.borderSide.color,
          MatCareTheme.lightSecondarySurface,
        ),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(
          light.inputDecorationTheme.errorStyle!.color!,
          MatCareTheme.lightSurface,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(light.colorScheme.onPrimary, light.colorScheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(MatCareTheme.primaryDark, MatCareTheme.lightSurface),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('dark theme keeps light text on dark surfaces and pink actions', () {
      expect(dark.brightness, Brightness.dark);
      expect(dark.textTheme.bodyMedium?.color, MatCareTheme.mainText);
      expect(dark.colorScheme.onSurface, MatCareTheme.mainText);
      expect(
        _contrast(dark.colorScheme.onPrimary, dark.colorScheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(MatCareTheme.secondaryText, MatCareTheme.background),
        greaterThanOrEqualTo(4.5),
      );
    });
  });
}
