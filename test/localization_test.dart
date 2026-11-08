import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/l10n/app_localizations.dart';
import 'package:flutter_application_2/services/locale_controller.dart';
import 'package:flutter_application_2/widgets/matcare_bottom_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppLocalizations', () {
    test('returns English strings by default', () {
      final l10n = AppLocalizations(const Locale('en'));
      expect(l10n.isSwahili, false);
      expect(l10n.navHome, 'Home');
      expect(l10n.navJourney, 'Journey');
      expect(l10n.settingsTitle, 'Settings');
      expect(l10n.bloodPressure, 'Blood Pressure');
      expect(l10n.weight, 'Weight');
      expect(l10n.emergencyTitle, 'Emergency SOS');
    });

    test('returns Kiswahili strings when sw locale is provided', () {
      final l10n = AppLocalizations(const Locale('sw'));
      expect(l10n.isSwahili, true);
      expect(l10n.navHome, 'Nyumbani');
      expect(l10n.navJourney, 'Safari Yangu');
      expect(l10n.navFindCare, 'Tafuta Huduma');
      expect(l10n.navHealth, 'Afya');
      expect(l10n.settingsTitle, 'Mipangilio');
      expect(l10n.languageTitle, 'Lugha');
      expect(l10n.bloodPressure, 'Shinikizo la Damu');
      expect(l10n.weight, 'Uzito');
      expect(l10n.emergencyTitle, 'Msaada wa Dharura');
    });

    test('delegate supports English and Kiswahili', () {
      const delegate = AppLocalizations.delegate;
      expect(delegate.isSupported(const Locale('en')), true);
      expect(delegate.isSupported(const Locale('sw')), true);
      expect(delegate.isSupported(const Locale('fr')), false);
    });
  });

  group('LocaleController', () {
    test('manages and toggles language code', () async {
      final controller = LocaleController();
      expect(controller.value.languageCode, 'en');
      expect(controller.isSwahili, false);

      await controller.setLanguageCode('sw');
      expect(controller.value.languageCode, 'sw');
      expect(controller.isSwahili, true);

      await controller.toggleLanguage();
      expect(controller.value.languageCode, 'en');
      expect(controller.isSwahili, false);
    });
  });

  group('Widget Localization', () {
    testWidgets('renders navigation destinations in Kiswahili', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('sw'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            bottomNavigationBar: MatCareBottomNavigation(
              currentIndex: 0,
              onTap: (_) {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Nyumbani'), findsOneWidget);
      expect(find.text('Safari Yangu'), findsOneWidget);
      expect(find.text('Tafuta Huduma'), findsOneWidget);
      expect(find.text('Afya'), findsOneWidget);
    });
  });
}

