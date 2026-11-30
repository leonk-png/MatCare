import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_2/models/health_record.dart';
import 'package:flutter_application_2/models/maternal_health_data.dart';
import 'package:flutter_application_2/repositories/health_records_repository.dart';
import 'package:flutter_application_2/repositories/matcare_repositories.dart';
import 'package:flutter_application_2/screens/health_screen.dart';
import 'package:flutter_application_2/services/clerk_auth_service.dart';

class _FakeAppointmentRepository implements AppointmentRepository {
  final List<AppointmentItem> items = [];

  @override
  Future<List<AppointmentItem>> listAppointments() async =>
      List.unmodifiable(items);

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
  Object? listError;
  Object? deleteError;

  @override
  Future<List<HealthRecord>> list({String? category}) async {
    if (listError != null) throw listError!;
    return List.unmodifiable(records);
  }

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
    if (deleteError != null) throw deleteError!;
    records.removeWhere((r) => r.id == id);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    ClerkAuthService.overrideIsAvailable = false;
  });

  tearDown(() {
    ClerkAuthService.overrideIsAvailable = null;
  });

  test(
    'local medical document references persist and can be removed',
    () async {
      await MaternalHealthStorage.saveLocalDocumentReferences([
        'Antenatal card',
        'Lab result',
      ]);
      expect(await MaternalHealthStorage.getLocalDocumentReferences(), [
        'Antenatal card',
        'Lab result',
      ]);

      await MaternalHealthStorage.saveLocalDocumentReferences(['Lab result']);
      expect(await MaternalHealthStorage.getLocalDocumentReferences(), [
        'Lab result',
      ]);
    },
  );

  testWidgets('does not invent health status, pregnancy week, or appointment', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HealthScreen(appointmentRepository: _FakeAppointmentRepository()),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Your health notes'), findsOneWidget);
    expect(find.text('WEEK 24'), findsNothing);
    expect(find.textContaining('20 Oct'), findsNothing);
    expect(find.textContaining('doing great'), findsNothing);
    expect(find.text('Preview danger alert state'), findsNothing);
    expect(find.text('URGENT'), findsNothing);
    expect(find.text('Not added'), findsOneWidget);
    expect(find.text('Iron + folic acid (IFAS)'), findsNothing);
    expect(find.text('Prenatal supplement'), findsNothing);
    expect(find.textContaining('Antenatal care'), findsNothing);
    expect(find.text('5-1-1 Rule:'), findsNothing);
    expect(find.text('No doctor contact saved yet.'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('cloud document upload requires a selected real file', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HealthScreen(
          healthRecordsRepository: _FakeHealthRecordsRepository(),
        ),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.ensureVisible(find.text('Upload medical document'));
    await tester.tap(find.text('Upload medical document'));
    await tester.pumpAndSettle();

    expect(find.text('Choose PDF or image (max 15 MB)'), findsOneWidget);
    final uploadButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Upload document'),
    );
    expect(uploadButton.onPressed, isNull);
  });

  testWidgets('HealthScreen loads and displays appointments from repository', (
    tester,
  ) async {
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
      MaterialApp(home: HealthScreen(appointmentRepository: appointmentRepo)),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Ultrasound Checkup'), findsOneWidget);
  });

  testWidgets('HealthScreen displays and deletes cloud medical documents', (
    tester,
  ) async {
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
      MaterialApp(home: HealthScreen(healthRecordsRepository: recordsRepo)),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Blood Test Results'), findsOneWidget);
    expect(find.textContaining('lab result'), findsOneWidget);

    // Cancel first to ensure an accidental tap does not delete the file.
    await tester.tap(find.byTooltip('Delete document'));
    await tester.pumpAndSettle();
    expect(find.text('Delete uploaded document?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(recordsRepo.records, hasLength(1));

    recordsRepo.deleteError = StateError('storage unavailable');
    await tester.tap(find.byTooltip('Delete document'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete document').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('It is still listed'), findsOneWidget);
    expect(find.text('Blood Test Results'), findsOneWidget);

    recordsRepo.deleteError = null;
    await tester.tap(find.byTooltip('Delete document'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete document').last);
    await tester.pumpAndSettle();

    expect(recordsRepo.records.isEmpty, isTrue);
    expect(find.text('Blood Test Results'), findsNothing);
  });

  testWidgets(
    'cloud document load failure is distinct from an empty account and can retry',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = _FakeHealthRecordsRepository()
        ..listError = StateError('private backend response detail');
      await tester.pumpWidget(
        MaterialApp(home: HealthScreen(healthRecordsRepository: repository)),
      );
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      await tester.ensureVisible(
        find.textContaining('Could not load cloud medical documents'),
      );
      expect(
        find.textContaining('Could not load cloud medical documents'),
        findsOneWidget,
      );
      expect(find.textContaining('No documents added yet'), findsNothing);
      expect(
        find.textContaining('private backend response detail'),
        findsNothing,
      );

      repository.listError = null;
      await tester.ensureVisible(find.text('Retry loading documents'));
      await tester.tap(find.text('Retry loading documents'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Could not load cloud medical documents'),
        findsNothing,
      );
      expect(find.textContaining('No documents added yet'), findsOneWidget);
    },
  );
}
