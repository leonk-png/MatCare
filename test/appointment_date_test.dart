import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/models/maternal_health_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'today remains the next appointment when stored without a time',
    () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      SharedPreferences.setMockInitialValues({
        'matcare_health_appointments': jsonEncode([
          AppointmentItem(
            id: 'past',
            title: 'Past visit',
            provider: '',
            facility: '',
            dateTime: yesterday,
          ).toJson(),
          AppointmentItem(
            id: 'today',
            title: 'Today visit',
            provider: '',
            facility: '',
            dateTime: today,
          ).toJson(),
        ]),
      });
      FlutterSecureStorage.setMockInitialValues({});

      final next = await MaternalHealthStorage.getNextAppointment();

      expect(next?.id, 'today');
    },
  );
}
