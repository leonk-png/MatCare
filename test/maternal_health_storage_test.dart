import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/models/maternal_health_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test(
    'concurrent tracker saves preserve history and queued sync actions',
    () async {
      final now = DateTime.utc(2026, 11, 12);
      await Future.wait([
        MaternalHealthStorage.saveBloodPressure(
          BloodPressureReading(systolic: 120, diastolic: 80, recordedAt: now),
        ),
        MaternalHealthStorage.saveBloodPressure(
          BloodPressureReading(systolic: 110, diastolic: 70, recordedAt: now),
        ),
      ]);

      final history = await MaternalHealthStorage.getBloodPressureHistory();
      expect(
        history.map((reading) => reading.systolic),
        containsAll([120, 110]),
      );

      final pending = await MaternalHealthStorage.getPendingSyncActions();
      expect(pending, hasLength(2));
      expect(pending.map((action) => action.id).toSet(), hasLength(2));
    },
  );
}
