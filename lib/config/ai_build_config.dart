/// Configuration constants for MatCare AI.
class AiBuildConfig {
  const AiBuildConfig._();

  /// Default Gemini API key for development/local builds.
  /// Must be supplied at build time: --dart-define=GEMINI_API_KEY=AIzaSy...
  /// Leave empty so the app safely falls back to Offline Knowledge mode when
  /// no key is provided, rather than making requests that will always fail.
  static const defaultGeminiApiKey = '';

  /// Primary fast Gemini model for maternal health education.
  /// Can be overridden at build time with `--dart-define=GEMINI_MODEL=...`.
  static const defaultGeminiModel = 'gemini-2.0-flash';
}
