import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Centralized localization for MatCare supporting English and Kiswahili.
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en', ''),
    Locale('sw', ''),
  ];

  bool get isSwahili => locale.languageCode == 'sw';

  // ── Navigation ─────────────────────────────────────────────────────────────
  String get navHome => isSwahili ? 'Nyumbani' : 'Home';
  String get navJourney => isSwahili ? 'Safari Yangu' : 'Journey';
  String get navFindCare => isSwahili ? 'Tafuta Huduma' : 'Find Care';
  String get navHealth => isSwahili ? 'Afya' : 'Health';
  String get navAiCare => isSwahili ? 'MatCare AI' : 'MatCare AI';

  // ── Settings ───────────────────────────────────────────────────────────────
  String get settingsTitle => isSwahili ? 'Mipangilio' : 'Settings';
  String get settingsSubtitle => isSwahili
      ? 'Binafsisha uzoefu wako wa MatCare.'
      : 'Personalize your MatCare experience.';
  String get preferencesSection =>
      isSwahili ? 'MAPENDELEO' : 'PREFERENCES';
  String get languageTitle => isSwahili ? 'Lugha' : 'Language';
  String get languageCurrent => isSwahili ? 'Kiswahili' : 'English';
  String get languageSubtitle => isSwahili
      ? 'Chagua kati ya Kiingereza na Kiswahili.'
      : 'Switch between English and Kiswahili.';
  String get selectLanguage => isSwahili ? 'Chagua Lugha' : 'Select Language';
  String get english => 'English';
  String get swahili => 'Kiswahili';
  String get accessibilityTitle => isSwahili ? 'Ufikivu' : 'Accessibility';
  String get accessibilitySubtitle => isSwahili
      ? 'MatCare inafuata mipangilio ya ukubwa wa maandishi na ufikivu wa kifaa chako.'
      : 'MatCare follows your device text size and accessibility settings.';
  String get notificationsSection => isSwahili ? 'ARIFA' : 'NOTIFICATIONS';
  String get pushNotificationsTitle =>
      isSwahili ? 'Arifa za simu' : 'Push notifications';
  String get pushNotificationsSubtitle => isSwahili
      ? 'Ruhusu MatCare kukutumia vikumbusho muhimu vya afya.'
      : 'Allow MatCare to send you important health updates.';
  String get accountSection => isSwahili ? 'AKAUNTI' : 'ACCOUNT';
  String get aboutSection => isSwahili ? 'KUHUSU' : 'ABOUT';
  String get signOut => isSwahili ? 'Toka kwenye akaunti' : 'Sign out';
  String get saveFailed => isSwahili
      ? 'Imeshindwa kuhifadhi mipangilio yako.'
      : 'Could not save your preferences.';

  // ── Health & Vitals ────────────────────────────────────────────────────────
  String get bloodPressure =>
      isSwahili ? 'Shinikizo la Damu' : 'Blood Pressure';
  String get weight => isSwahili ? 'Uzito' : 'Weight';
  String get mood => isSwahili ? 'Hali ya Hisia' : 'Mood';
  String get symptoms => isSwahili ? 'Dalili' : 'Symptoms';
  String get kickCounter =>
      isSwahili ? 'Hesabu ya Mateke' : 'Kick Counter';
  String get contractions =>
      isSwahili ? 'Kipima Uchungu' : 'Contraction Timer';
  String get appointments => isSwahili ? 'Miadi' : 'Appointments';
  String get healthRecords =>
      isSwahili ? 'Rekodi za Afya' : 'Health Records';
  String get emergencyTitle =>
      isSwahili ? 'Msaada wa Dharura' : 'Emergency SOS';
  String get callAmbulance =>
      isSwahili ? 'Piga Simu ya Ambulensi' : 'Call Ambulance';
  String get emergencyContacts =>
      isSwahili ? 'Watu wa Dharura' : 'Emergency Contacts';

  // ── Common Actions ─────────────────────────────────────────────────────────
  String get save => isSwahili ? 'Hifadhi' : 'Save';
  String get cancel => isSwahili ? 'Ghairi' : 'Cancel';
  String get delete => isSwahili ? 'Futa' : 'Delete';
  String get close => isSwahili ? 'Funga' : 'Close';
  String get retry => isSwahili ? 'Jaribu Tena' : 'Retry';
  String get loading => isSwahili ? 'Inapakia...' : 'Loading...';
  String get success => isSwahili ? 'Imefaulu' : 'Success';
  String get error => isSwahili ? 'Hitilafu' : 'Error';
  String get edit => isSwahili ? 'Hariri' : 'Edit';
  String get back => isSwahili ? 'Rudi' : 'Back';
  String get next => isSwahili ? 'Endelea' : 'Next';
  String get confirm => isSwahili ? 'Thibitisha' : 'Confirm';
  String get week => isSwahili ? 'Wiki' : 'Week';
  String get today => isSwahili ? 'Leo' : 'Today';

  // ── Home & Journey ─────────────────────────────────────────────────────────
  String get welcomeBack => isSwahili ? 'Karibu tena' : 'Welcome back';
  String get todaysFocus => isSwahili ? 'Kipau Mbele cha Leo' : "Today's Focus";
  String get quickActions => isSwahili ? 'Hatua za Haraka' : 'Quick Actions';
  String get logVitals => isSwahili ? 'Rekodi Afya' : 'Log Vitals';
  String get viewJourney =>
      isSwahili ? 'Tazama Safari Yangu' : 'View Journey';
  String get pregnancyTimeline =>
      isSwahili ? 'Ratiba ya Ujauzito' : 'Pregnancy Timeline';

  // ── Auth ───────────────────────────────────────────────────────────────────
  String get signIn => isSwahili ? 'Ingia' : 'Sign in';
  String get createAccount => isSwahili ? 'Fungua Akaunti' : 'Create Account';
  String get email => isSwahili ? 'Barua pepe' : 'Email';
  String get password => isSwahili ? 'Nenosiri' : 'Password';
  String get fullName => isSwahili ? 'Jina Kamili' : 'Full Name';
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'sw'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

