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

@JS('matcareClerkAuth.verifySignIn')
external JSPromise<JSString> _verifySignIn(JSString key, JSString code);

@JS('matcareClerkAuth.resendSignInCode')
external JSPromise<JSAny?> _resendSignInCode(JSString key);

@JS('matcareClerkAuth.requestPasswordReset')
external JSPromise<JSString> _requestPasswordReset(
  JSString key,
  JSString email,
);

@JS('matcareClerkAuth.completePasswordReset')
external JSPromise<JSString> _completePasswordReset(
  JSString key,
  JSString code,
  JSString newPassword,
);

@JS('matcareClerkAuth.signInSocial')
external JSPromise<JSAny?> _signInSocial(
  JSString key,
  JSString provider,
  JSString callbackURL,
);

@JS('matcareClerkAuth.currentUser')
external JSPromise<JSString> _currentUser(JSString key);

@JS('matcareClerkAuth.updateUserProfile')
external JSPromise<JSString> _updateUserProfile(JSString key, JSString name);

@JS('matcareClerkAuth.openUserProfile')
external JSPromise<JSAny?> _openUserProfile(JSString key);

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

Future<String> verifySignIn(String key, String code) =>
    _verifySignIn(key.toJS, code.toJS).toDart.then((v) => v.toDart);

Future<void> resendSignInCode(String key) async {
  await _resendSignInCode(key.toJS).toDart;
}

Future<String> requestPasswordReset(String key, String email) =>
    _requestPasswordReset(key.toJS, email.toJS).toDart.then((v) => v.toDart);

Future<String> completePasswordReset(
  String key,
  String code,
  String newPassword,
) => _completePasswordReset(
  key.toJS,
  code.toJS,
  newPassword.toJS,
).toDart.then((v) => v.toDart);

Future<void> signInSocial(
  String key,
  String provider,
  String callbackURL,
) async {
  await _signInSocial(key.toJS, provider.toJS, callbackURL.toJS).toDart;
}

Future<String> currentUser(String key) =>
    _currentUser(key.toJS).toDart.then((v) => v.toDart);

Future<String> updateUserProfile(String key, String name) =>
    _updateUserProfile(key.toJS, name.toJS).toDart.then((v) => v.toDart);

Future<void> openUserProfile(String key) async {
  await _openUserProfile(key.toJS).toDart;
}

Future<String> accessToken(String key) =>
    _accessToken(key.toJS).toDart.then((v) => v.toDart);

Future<void> signOut(String key) async {
  await _signOut(key.toJS).toDart;
}

Future<void> deleteAccount(String key) async {
  await _deleteAccount(key.toJS).toDart;
}
