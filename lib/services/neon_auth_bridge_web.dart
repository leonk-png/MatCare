@JS()
library;

import 'dart:js_interop';

const bool isSupported = true;

@JS('matcareNeonAuth.signUp')
external JSPromise<JSString> _signUp(
  JSString baseUrl,
  JSString email,
  JSString password,
  JSString name,
);

@JS('matcareNeonAuth.signIn')
external JSPromise<JSString> _signIn(
  JSString baseUrl,
  JSString email,
  JSString password,
);

@JS('matcareNeonAuth.signInSocial')
external JSPromise<JSString> _signInSocial(
  JSString baseUrl,
  JSString provider,
  JSString callbackURL,
);

@JS('matcareNeonAuth.currentUser')
external JSPromise<JSString> _currentUser(JSString baseUrl);

@JS('matcareNeonAuth.accessToken')
external JSPromise<JSString> _accessToken(JSString baseUrl);

@JS('matcareNeonAuth.signOut')
external JSPromise<JSAny?> _signOut(JSString baseUrl);

Future<String> signUp(
  String baseUrl,
  String email,
  String password,
  String name,
) => _signUp(
  baseUrl.toJS,
  email.toJS,
  password.toJS,
  name.toJS,
).toDart.then((value) => value.toDart);

Future<String> signIn(String baseUrl, String email, String password) => _signIn(
  baseUrl.toJS,
  email.toJS,
  password.toJS,
).toDart.then((value) => value.toDart);

Future<void> signInSocial(
  String baseUrl,
  String provider,
  String callbackURL,
) async {
  await _signInSocial(baseUrl.toJS, provider.toJS, callbackURL.toJS).toDart;
}

Future<String> currentUser(String baseUrl) =>
    _currentUser(baseUrl.toJS).toDart.then((value) => value.toDart);

Future<String> accessToken(String baseUrl) =>
    _accessToken(baseUrl.toJS).toDart.then((value) => value.toDart);

Future<void> signOut(String baseUrl) async {
  await _signOut(baseUrl.toJS).toDart;
}
