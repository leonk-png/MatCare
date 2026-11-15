const bool isSupported = false;

Future<String> signUp(String key, String email, String password, String name) =>
    Future<String>.error(
      UnsupportedError('Clerk sign-up is available in the Flutter web app.'),
    );

Future<String> signIn(String key, String email, String password) =>
    Future<String>.error(
      UnsupportedError('Clerk sign-in is available in the Flutter web app.'),
    );

Future<String> verifySignIn(String key, String code) => Future<String>.error(
  UnsupportedError(
    'Clerk sign-in verification is available in the Flutter web app.',
  ),
);

Future<void> resendSignInCode(String key) => Future<void>.error(
  UnsupportedError(
    'Clerk sign-in verification is available in the Flutter web app.',
  ),
);

Future<String> verifySignUp(String key, String code) => Future<String>.error(
  UnsupportedError(
    'Clerk email verification is available in the Flutter web app.',
  ),
);

Future<String> requestPasswordReset(String key, String email) =>
    Future<String>.error(
      UnsupportedError('Password reset is available in the Flutter web app.'),
    );

Future<String> completePasswordReset(
  String key,
  String code,
  String newPassword,
) => Future<String>.error(
  UnsupportedError('Password reset is available in the Flutter web app.'),
);

Future<void> signInSocial(String key, String provider, String callbackURL) =>
    Future<void>.error(
      UnsupportedError('Social sign-in is available in the Flutter web app.'),
    );

Future<String> currentUser(String key) => Future<String>.error(
  UnsupportedError('Clerk sessions are available in the Flutter web app.'),
);

Future<String> updateUserProfile(String key, String name) =>
    Future<String>.error(
      UnsupportedError('Profile updates are available in the Flutter web app.'),
    );

Future<void> openUserProfile(String key) => Future<void>.error(
  UnsupportedError('User profile modal is available in the Flutter web app.'),
);

Future<String> accessToken(String key) => Future<String>.error(
  UnsupportedError('Clerk tokens are available in the Flutter web app.'),
);

Future<void> signOut(String key) => Future<void>.error(
  UnsupportedError('Clerk sign-out is available in the Flutter web app.'),
);

Future<void> deleteAccount(String key) => Future<void>.error(
  UnsupportedError(
    'Clerk account deletion is available in the Flutter web app.',
  ),
);
