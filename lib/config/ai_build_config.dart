/// Configuration constants for MatCare AI.
class AiBuildConfig {
  const AiBuildConfig._();

  /// Default Gemini API key for development/local builds.
  /// Can be overridden at build time with `--dart-define=GEMINI_API_KEY=...`.
  static const defaultGeminiApiKey =
      'AQ.Ab8RN6K_5Vq8WkNeX0K1Mr8-ET5bhQ4F2Z5jbgkiRZJc7eZqrQ';

  /// Primary fast Gemini model for maternal health education.
  /// Can be overridden at build time with `--dart-define=GEMINI_MODEL=...`.
  static const defaultGeminiModel = 'gemini-3-flash-preview';
}
