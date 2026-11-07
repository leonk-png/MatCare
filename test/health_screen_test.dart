import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/models/health_record.dart';
import 'package:flutter_application_2/models/maternal_health_data.dart';
import 'package:flutter_application_2/repositories/health_records_repository.dart';
import 'package:flutter_application_2/repositories/matcare_repositories.dart';
import 'package:flutter_application_2/screens/health_screen.dart';

class _FakeAppointmentRepository implements AppointmentRepository {
  final List<AppointmentItem> items = [];

  @override
  Future<List<AppointmentItem>> listAppointments() async => List.unmodifiable(items);

  @override
  Future<void> save(AppointmentItem appointment) async {
    items.removeWhere((i) => i.id == appointment.id);
    items.add(appointment);
  }

  @override
  Future<void> cancel(String appointmentId) async {
    items.removeWhere((i) => i.id == appointmentId);
  }
}

class _FakeHealthRecordsRepository implements HealthRecordsRepository {
  final List<HealthRecord> records = [];

  @override
  Future<List<HealthRecord>> list({String? category}) async => List.unmodifiable(records);

  @override
  Future<HealthRecord> upload({
    required String filePath,
    required String fileName,
    required String title,
    required String category,
  }) async {
    final record = HealthRecord(
      id: 'fake-id',
      title: title,
      category: category,
      fileName: fileName,
      mimeType: 'application/pdf',
      fileSize: 1024,
      uploadedAt: DateTime.now(),
    );
    records.add(record);
    return record;
  }

  @override
  Future<HealthRecord> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String title,
    required String category,
  }) async {
    final record = HealthRecord(
      id: 'fake-id-${records.length + 1}',
      title: title,
      category: category,
      fileName: fileName,
      mimeType: 'application/pdf',
      fileSize: bytes.length,
      uploadedAt: DateTime.now(),
    );
    records.add(record);
    return record;
  }

  @override
  Future<Uint8List> download(String id) async => Uint8List(0);

  @override
  Future<void> delete(String id) async {
    records.removeWhere((r) => r.id == id);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('HealthScreen loads and displays appointments from repository', (tester) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final appointmentRepo = _FakeAppointmentRepository();
    appointmentRepo.items.add(
      AppointmentItem(
        id: 'test-appt-1',
        title: 'Ultrasound Checkup',
        provider: 'Dr. Smith',
        facility: 'City Clinic',
        dateTime: DateTime.now().add(const Duration(days: 3)),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HealthScreen(
          appointmentRepository: appointmentRepo,
        ),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Ultrasound Checkup'), findsOneWidget);
  });

  testWidgets('HealthScreen displays and deletes cloud medical documents', (tester) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final recordsRepo = _FakeHealthRecordsRepository();
    recordsRepo.records.add(
      HealthRecord(
        id: 'rec-1',
        title: 'Blood Test Results',
        category: 'lab_result',
        fileName: 'blood_test.pdf',
        mimeType: 'application/pdf',
        fileSize: 2048,
        uploadedAt: DateTime.now(),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HealthScreen(
          healthRecordsRepository: recordsRepo,
        ),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Blood Test Results'), findsOneWidget);
    expect(find.textContaining('lab result'), findsOneWidget);

    // Tap delete button for the document
    await tester.tap(find.byTooltip('Delete document'));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(recordsRepo.records.isEmpty, isTrue);
    expect(find.text('Blood Test Results'), findsNothing);
  });
}
