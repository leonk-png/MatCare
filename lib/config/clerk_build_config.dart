/// Public Clerk configuration. The publishable key is safe for client builds.
class ClerkBuildConfig {
  const ClerkBuildConfig._();

  // Development defaults keep local Flutter tests and debug runs usable.
  // Release workflows override these with publisher-owned settings.
  static const publishableKey =
      'pk_test_ZXZvbHZlZC1tdWxlLTQ2Ni5jbGVyay5hY2NvdW50cy5kZXYk';
  static const googleAuthEnabled = true;
  static const appleAuthEnabled = true;
  static const accountCreationEnabled = true;
  static const accountDeletionEnabled = true;
}
