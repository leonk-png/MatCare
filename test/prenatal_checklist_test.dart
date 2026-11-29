// ignore_for_file: lines_longer_than_80_chars

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_2/data/prenatal_clinical_tests_data.dart';
import 'package:flutter_application_2/models/fundal_height_reading.dart';
import 'package:flutter_application_2/models/prenatal_clinical_test.dart';

void main() {
  // Required so Color comparisons don't crash in a headless test.
  TestWidgetsFlutterBinding.ensureInitialized();

  // ═══════════════════════════════════════════════════════════════════════════
  // PrenatalClinicalTestsData — dataset integrity
  // ═══════════════════════════════════════════════════════════════════════════
  group('PrenatalClinicalTestsData.allTests', () {
    test('contains at least 13 evidence-based tests', () {
      expect(PrenatalClinicalTestsData.allTests.length, greaterThanOrEqualTo(13));
    });

    test('all tests have non-empty id, title and shortDescription', () {
      for (final t in PrenatalClinicalTestsData.allTests) {
        expect(t.id.trim(), isNotEmpty, reason: 'id empty for ${t.title}');
        expect(t.title.trim(), isNotEmpty, reason: 'title empty for id=${t.id}');
        expect(t.shortDescription.trim(), isNotEmpty, reason: 'shortDescription empty for ${t.id}');
      }
    });

    test('weekStart <= weekEnd for every test', () {
      for (final t in PrenatalClinicalTestsData.allTests) {
        expect(t.weekStart, lessThanOrEqualTo(t.weekEnd),
            reason: '${t.id}: weekStart (${t.weekStart}) > weekEnd (${t.weekEnd})');
      }
    });

    test('all test ids are unique', () {
      final ids = PrenatalClinicalTestsData.allTests.map((t) => t.id).toList();
      expect(ids.toSet().length, equals(ids.length), reason: 'Duplicate test IDs found');
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // isDueInWeek / isPastDue / isUpcoming
  // ═══════════════════════════════════════════════════════════════════════════
  group('PrenatalClinicalTest — week status helpers', () {
    // Build a minimal test without Flutter Color (avoids binding issues).
    const nipt = PrenatalClinicalTest(
      id: 'nipt_cfdna_screening',
      title: 'NIPT',
      shortDescription: 'Chromosomal screening',
      clinicalRationale: 'Screens for trisomies',
      weekStart: 10,
      weekEnd: 13,
      trimester: PrenatalTrimester.first,
      whatToExpect: 'Blood draw',
    );

    test('isDueInWeek returns true within window', () {
      expect(nipt.isDueInWeek(10), isTrue);
      expect(nipt.isDueInWeek(12), isTrue);
      expect(nipt.isDueInWeek(13), isTrue);
    });

    test('isDueInWeek returns false outside window', () {
      expect(nipt.isDueInWeek(9), isFalse);
      expect(nipt.isDueInWeek(14), isFalse);
    });

    test('isPastDue returns true only when week > weekEnd', () {
      expect(nipt.isPastDue(14), isTrue);
      expect(nipt.isPastDue(13), isFalse);
    });

    test('isUpcoming returns true only when week < weekStart', () {
      expect(nipt.isUpcoming(9), isTrue);
      expect(nipt.isUpcoming(10), isFalse);
    });

    test('weekRangeLabel formats correctly', () {
      expect(nipt.weekRangeLabel, equals('Weeks 10–13'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Key clinical milestone coverage — by gestational week
  // ═══════════════════════════════════════════════════════════════════════════
  group('Clinical milestones — Week 10–13 (1st Trimester)', () {
    test('NIPT is due at week 12', () {
      final ids = PrenatalClinicalTestsData.allTests
          .where((t) => t.isDueInWeek(12))
          .map((t) => t.id)
          .toSet();
      expect(ids, contains('nipt_cfdna_screening'));
    });

    test('NT ultrasound is due at week 12', () {
      final ids = PrenatalClinicalTestsData.allTests
          .where((t) => t.isDueInWeek(12))
          .map((t) => t.id)
          .toSet();
      expect(ids, contains('dating_nt_ultrasound'));
    });
  });

  group('Clinical milestones — Week 18–22 (Anatomy Scan)', () {
    test('Anatomy scan (level II) is due at week 20', () {
      final ids = PrenatalClinicalTestsData.allTests
          .where((t) => t.isDueInWeek(20))
          .map((t) => t.id)
          .toSet();
      expect(ids, contains('anatomy_scan_level2'));
    });

    test('Anatomy scan is marked as a key milestone', () {
      final test = PrenatalClinicalTestsData.allTests
          .firstWhere((t) => t.id == 'anatomy_scan_level2');
      expect(test.isKeyMilestone, isTrue);
    });
  });

  group('Clinical milestones — Week 24–28 (GDM & Rhogam)', () {
    test('Glucose tolerance test is due at week 26', () {
      final ids = PrenatalClinicalTestsData.allTests
          .where((t) => t.isDueInWeek(26))
          .map((t) => t.id)
          .toSet();
      expect(ids, contains('glucose_tolerance_test'));
    });

    test('Rh antibody / Rhogam is due at week 28', () {
      final ids = PrenatalClinicalTestsData.allTests
          .where((t) => t.isDueInWeek(28))
          .map((t) => t.id)
          .toSet();
      expect(ids, contains('rh_antibody_rhogam'));
    });
  });

  group('Clinical milestones — Week 35–37 (GBS & Birth Plan)', () {
    test('Group B Strep swab is due at week 36', () {
      final ids = PrenatalClinicalTestsData.allTests
          .where((t) => t.isDueInWeek(36))
          .map((t) => t.id)
          .toSet();
      expect(ids, contains('group_b_strep_gbs'));
    });

    test('Birth plan review is due at week 36', () {
      final ids = PrenatalClinicalTestsData.allTests
          .where((t) => t.isDueInWeek(36))
          .map((t) => t.id)
          .toSet();
      expect(ids, contains('birth_plan_review'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // PrenatalTrimester enum helpers
  // ═══════════════════════════════════════════════════════════════════════════
  group('PrenatalTrimester.fromWeek', () {
    test('weeks 1–13 → first trimester', () {
      for (final w in [1, 6, 10, 13]) {
        expect(PrenatalTrimester.fromWeek(w), equals(PrenatalTrimester.first),
            reason: 'week $w should be first trimester');
      }
    });

    test('weeks 14–27 → second trimester', () {
      for (final w in [14, 20, 24, 27]) {
        expect(PrenatalTrimester.fromWeek(w), equals(PrenatalTrimester.second),
            reason: 'week $w should be second trimester');
      }
    });

    test('weeks 28–42 → third trimester', () {
      for (final w in [28, 32, 36, 40, 42]) {
        expect(PrenatalTrimester.fromWeek(w), equals(PrenatalTrimester.third),
            reason: 'week $w should be third trimester');
      }
    });

    test('displayName includes expected week ranges', () {
      expect(PrenatalTrimester.first.displayName, contains('1'));
      expect(PrenatalTrimester.second.displayName, contains('14'));
      expect(PrenatalTrimester.third.displayName, contains('28'));
    });

    test('shortName returns non-empty label for every trimester', () {
      for (final t in PrenatalTrimester.values) {
        expect(t.shortName.trim(), isNotEmpty, reason: '${t.name} shortName is empty');
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // FundalHeightReading — JSON round-trip
  // ═══════════════════════════════════════════════════════════════════════════
  group('FundalHeightReading JSON serialisation', () {
    final reading = FundalHeightReading(
      valueCm: 28.5,
      recordedAt: DateTime.utc(2026, 6, 15, 10, 30),
    );

    test('toJson produces required keys', () {
      final json = reading.toJson();
      expect(json.containsKey('valueCm'), isTrue);
      expect(json.containsKey('recordedAt'), isTrue);
    });

    test('fromJson → toJson round-trip preserves all fields', () {
      final json = reading.toJson();
      final restored = FundalHeightReading.fromJson(json);
      expect(restored.valueCm, closeTo(reading.valueCm, 0.001));
      expect(
        restored.recordedAt.toIso8601String(),
        equals(reading.recordedAt.toIso8601String()),
      );
    });

    test('display getter formats with one decimal place', () {
      expect(reading.display, equals('28.5 cm'));
    });

    test('fromJson parses a plain JSON map correctly', () {
      final json = <String, dynamic>{
        'valueCm': 32.0,
        'recordedAt': '2026-07-01T09:00:00.000Z',
      };
      final r = FundalHeightReading.fromJson(json);
      expect(r.valueCm, equals(32.0));
      expect(r.recordedAt.year, equals(2026));
    });

    test('integer valueCm from JSON is converted to double', () {
      final json = <String, dynamic>{
        'valueCm': 30,
        'recordedAt': '2026-08-01T00:00:00.000Z',
      };
      final r = FundalHeightReading.fromJson(json);
      expect(r.valueCm, isA<double>());
      expect(r.valueCm, equals(30.0));
    });
  });
}
