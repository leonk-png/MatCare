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

  /// Returns the Kiswahili equivalent when available, with English as fallback.
  String text(String english, String kiswahili) =>
      isSwahili ? kiswahili : english;

  // ── Navigation ─────────────────────────────────────────────────────────────
  String get navHome => isSwahili ? 'Nyumbani' : 'Home';
  String get navJourney => isSwahili ? 'Safari Yangu' : 'Journey';
  String get navFindCare => isSwahili ? 'Tafuta Huduma' : 'Find Care';
  String get navHealth => isSwahili ? 'Afya' : 'Health';
  String get navAiCare => isSwahili ? 'MatCare AI' : 'MatCare AI';

  // ── Settings ───────────────────────────────────────────────────────────────
  String get settingsTitle => isSwahili ? 'Mipangilio' : 'Settings';
  String get settingsSubtitle => isSwahili
      ? 'Badilisha jinsi unavyotumia MatCare.'
      : 'Personalize your MatCare experience.';
  String get preferencesSection => isSwahili ? 'CHAGUO' : 'PREFERENCES';
  String get languageTitle => isSwahili ? 'Lugha' : 'Language';
  String get languageCurrent => isSwahili ? 'Kiswahili' : 'English';
  String get languageSubtitle => isSwahili
      ? 'Chagua kutumia Kiingereza au Kiswahili.'
      : 'Switch between English and Kiswahili.';
  String get selectLanguage => isSwahili ? 'Chagua lugha' : 'Select Language';
  String get english => 'English';
  String get swahili => 'Kiswahili';
  String get accessibilityTitle => isSwahili ? 'Ufikivu' : 'Accessibility';
  String get accessibilitySubtitle => isSwahili
      ? 'MatCare hutumia mipangilio ya ukubwa wa maandishi na ufikivu ya kifaa chako.'
      : 'MatCare follows your device text size and accessibility settings.';
  String get notificationsSection => isSwahili ? 'ARIFA' : 'NOTIFICATIONS';
  String get pushNotificationsTitle =>
      isSwahili ? 'Arifa za programu' : 'Push notifications';
  String get pushNotificationsSubtitle => isSwahili
      ? 'Ruhusu MatCare ikutumie vikumbusho muhimu kuhusu afya yako.'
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
  String get mood => isSwahili ? 'Hisia' : 'Mood';
  String get symptoms => isSwahili ? 'Dalili' : 'Symptoms';
  String get kickCounter =>
      isSwahili ? 'Kihesabu mateke ya mtoto' : 'Kick Counter';
  String get contractions =>
      isSwahili ? 'Kipima muda wa mikazo ya uzazi' : 'Contraction Timer';
  String get appointments => isSwahili ? 'Miadi' : 'Appointments';
  String get healthRecords => isSwahili ? 'Rekodi za Afya' : 'Health Records';
  String get emergencyTitle =>
      isSwahili ? 'Msaada wa Dharura' : 'Emergency SOS';
  String get callAmbulance =>
      isSwahili ? 'Piga simu kuomba ambulensi' : 'Call Ambulance';
  String get emergencyContacts =>
      isSwahili ? 'Mawasiliano ya dharura' : 'Emergency Contacts';

  // ── Common Actions ─────────────────────────────────────────────────────────
  String get save => isSwahili ? 'Hifadhi' : 'Save';
  String get cancel => isSwahili ? 'Ghairi' : 'Cancel';
  String get delete => isSwahili ? 'Futa' : 'Delete';
  String get close => isSwahili ? 'Funga' : 'Close';
  String get retry => isSwahili ? 'Jaribu tena' : 'Retry';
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
  String get todaysFocus => isSwahili ? 'Kipaumbele cha leo' : "Today's Focus";
  String get quickActions => isSwahili ? 'Vitendo vya haraka' : 'Quick Actions';
  String get logVitals => isSwahili ? 'Rekodi vipimo vya afya' : 'Log Vitals';
  String get viewJourney => isSwahili ? 'Tazama Safari Yangu' : 'View Journey';
  String get pregnancyTimeline =>
      isSwahili ? 'Ratiba ya Ujauzito' : 'Pregnancy Timeline';

  // ── Auth ───────────────────────────────────────────────────────────────────
  String get signIn => isSwahili ? 'Ingia' : 'Sign in';
  String get createAccount => isSwahili ? 'Fungua akaunti' : 'Create Account';
  String get email => isSwahili ? 'Barua pepe' : 'Email';
  String get password => isSwahili ? 'Nenosiri' : 'Password';
  String get fullName => isSwahili ? 'Jina kamili' : 'Full Name';
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'sw'].contains(locale.languageCode);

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
