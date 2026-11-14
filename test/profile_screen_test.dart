import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/models/maternal_profile.dart';
import 'package:flutter_application_2/repositories/matcare_repositories.dart';
import 'package:flutter_application_2/screens/profile_screen.dart';

class _FakeUserProfileRepository implements UserProfileRepository {
  _FakeUserProfileRepository(this.profile);
  MaternalProfile profile;
  bool saveCalled = false;

  @override
  Future<MaternalProfile> getProfile() async => profile;

  @override
  Future<void> saveProfile(MaternalProfile updated) async {
    saveCalled = true;
    profile = updated;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('ProfileScreen loads user profile from repository', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _FakeUserProfileRepository(
      const MaternalProfile(userName: 'Amina Kimani', dueDate: null),
    );

    await tester.pumpWidget(MaterialApp(home: ProfileScreen(repository: repo)));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Amina Kimani'), findsWidgets);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
