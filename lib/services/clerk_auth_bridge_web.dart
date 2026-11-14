@JS()
library;

import 'dart:js_interop';

const bool isSupported = true;

@JS('matcareClerkAuth.signUp')
external JSPromise<JSString> _signUp(
  JSString key,
  JSString email,
  JSString password,
  JSString name,
);
@JS('matcareClerkAuth.verifySignUp')
external JSPromise<JSString> _verifySignUp(JSString key, JSString code);
@JS('matcareClerkAuth.signIn')
external JSPromise<JSString> _signIn(
  JSString key,
  JSString email,
  JSString password,
);
@JS('matcareClerkAuth.signInSocial')
external JSPromise<JSAny?> _signInSocial(
  JSString key,
  JSString provider,
  JSString callbackURL,
);
@JS('matcareClerkAuth.currentUser')
external JSPromise<JSString> _currentUser(JSString key);
@JS('matcareClerkAuth.accessToken')
external JSPromise<JSString> _accessToken(JSString key);
@JS('matcareClerkAuth.signOut')
external JSPromise<JSAny?> _signOut(JSString key);
@JS('matcareClerkAuth.deleteAccount')
external JSPromise<JSAny?> _deleteAccount(JSString key);

Future<String> signUp(String key, String email, String password, String name) =>
    _signUp(
      key.toJS,
      email.toJS,
      password.toJS,
      name.toJS,
    ).toDart.then((v) => v.toDart);
Future<String> verifySignUp(String key, String code) =>
    _verifySignUp(key.toJS, code.toJS).toDart.then((v) => v.toDart);
Future<String> signIn(String key, String email, String password) =>
    _signIn(key.toJS, email.toJS, password.toJS).toDart.then((v) => v.toDart);
Future<void> signInSocial(
  String key,
  String provider,
  String callbackURL,
) async {
  await _signInSocial(key.toJS, provider.toJS, callbackURL.toJS).toDart;
}

Future<String> currentUser(String key) =>
    _currentUser(key.toJS).toDart.then((v) => v.toDart);
Future<String> accessToken(String key) =>
    _accessToken(key.toJS).toDart.then((v) => v.toDart);
Future<void> signOut(String key) async {
  await _signOut(key.toJS).toDart;
}

Future<void> deleteAccount(String key) async {
  await _deleteAccount(key.toJS).toDart;
}
