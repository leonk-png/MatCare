const bool isSupported = false;

Future<String> signUp(
  String baseUrl,
  String email,
  String password,
  String name,
) => Future<String>.error(
  UnsupportedError(
    'Neon Auth signup currently requires the Flutter web build.',
  ),
);

Future<String> signIn(String baseUrl, String email, String password) =>
    Future<String>.error(
      UnsupportedError(
        'Neon Auth sign-in currently requires the Flutter web build.',
      ),
    );

Future<void> signInSocial(
  String baseUrl,
  String provider,
  String callbackURL,
) => Future<void>.error(
  UnsupportedError('Social sign-in currently requires the Flutter web build.'),
);

Future<String> currentUser(String baseUrl) => Future<String>.error(
  UnsupportedError(
    'Neon Auth sessions currently require the Flutter web build.',
  ),
);

Future<String> accessToken(String baseUrl) => Future<String>.error(
  UnsupportedError('Neon Auth tokens currently require the Flutter web build.'),
);

Future<void> signOut(String baseUrl) => Future<void>.error(
  UnsupportedError(
    'Neon Auth sign-out currently requires the Flutter web build.',
  ),
);
