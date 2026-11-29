import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_2/models/postpartum_data.dart';

void main() {
  group('PostpartumProfile', () {
    test('daysPostpartum calculates elapsed days from birth date', () {
      final fiveDaysAgo = DateTime.now().subtract(const Duration(days: 5));
      final profile = PostpartumProfile(
        isPostpartumActive: true,
        babyName: 'Leo',
        babyBirthDate: fiveDaysAgo,
      );

      expect(profile.daysPostpartum, equals(5));
      expect(profile.weeksPostpartum, equals(0));
    });

    test('weeksPostpartum calculates completed postpartum weeks', () {
      final twentyDaysAgo = DateTime.now().subtract(const Duration(days: 21));
      final profile = PostpartumProfile(
        isPostpartumActive: true,
        babyName: 'Mia',
        babyBirthDate: twentyDaysAgo,
      );

      expect(profile.daysPostpartum, equals(21));
      expect(profile.weeksPostpartum, equals(3));
    });

    test('toJson and fromJson serialize profile accurately', () {
      final profile = PostpartumProfile(
        isPostpartumActive: true,
        babyName: 'Alexander',
        babyBirthDate: DateTime.utc(2026, 7, 10),
        birthType: 'c_section',
        birthWeightKg: 3.45,
        gestationalWeeksAtBirth: 39,
        notes: 'Gentle cesarean, doing well.',
      );

      final json = profile.toJson();
      final restored = PostpartumProfile.fromJson(json);

      expect(restored.isPostpartumActive, isTrue);
      expect(restored.babyName, equals('Alexander'));
      expect(restored.birthType, equals('c_section'));
      expect(restored.birthWeightKg, equals(3.45));
      expect(restored.gestationalWeeksAtBirth, equals(39));
      expect(restored.notes, equals('Gentle cesarean, doing well.'));
    });
  });

  group('EPDS Screening Protocol', () {
    test('contains 10 standardized clinical questions', () {
      expect(EpdsQuestionsData.questions.length, equals(10));
      for (final q in EpdsQuestionsData.questions) {
        final options = q['options'] as List;
        expect(options.length, equals(4), reason: 'Question ${q["number"]} should have 4 options');
      }
    });

    test('Question 10 specifically screens for thoughts of self-harm', () {
      final q10 = EpdsQuestionsData.questions.firstWhere((q) => q['number'] == 10);
      expect(q10['text'].toString().toLowerCase(), contains('harming myself'));
    });

    test('determineRecommendation returns low risk for scores 0–9', () {
      final rec = EpdsAssessment.determineRecommendation(7, false);
      expect(rec.toLowerCase(), contains('low likelihood'));
    });

    test('determineRecommendation returns moderate distress for scores 10–12', () {
      final rec = EpdsAssessment.determineRecommendation(11, false);
      expect(rec.toLowerCase(), contains('moderate'));
    });

    test('determineRecommendation returns high probability for scores 13+', () {
      final rec = EpdsAssessment.determineRecommendation(15, false);
      expect(rec.toLowerCase(), contains('high probability'));
      expect(rec.toLowerCase(), contains('clinical evaluation'));
    });

    test('determineRecommendation prioritizes URGENT self-harm warning when flagged', () {
      final rec = EpdsAssessment.determineRecommendation(4, true);
      expect(rec, contains('URGENT'));
      expect(rec, contains('self-harm'));
      expect(rec, contains('hotline'));
    });

    test('EpdsAssessment JSON serialization round-trip', () {
      final assessment = EpdsAssessment(
        id: 'epds_001',
        recordedAt: DateTime.utc(2026, 8, 20, 10, 0),
        scores: const [0, 1, 1, 0, 1, 0, 1, 0, 0, 0],
        totalScore: 4,
        hasSelfHarmFlag: false,
        clinicalRecommendation: 'Low likelihood of depressive illness.',
      );

      final json = assessment.toJson();
      final restored = EpdsAssessment.fromJson(json);

      expect(restored.id, equals('epds_001'));
      expect(restored.totalScore, equals(4));
      expect(restored.hasSelfHarmFlag, isFalse);
      expect(restored.scores.length, equals(10));
    });
  });

  group('LochiaRecoveryLog', () {
    test('hasRedFlags flags golf-ball sized clots', () {
      final log = LochiaRecoveryLog(
        id: 'l_01',
        recordedAt: DateTime.utc(2026, 8, 1),
        hasLargeClots: true,
      );
      expect(log.hasRedFlags, isTrue);
    });

    test('hasRedFlags flags fever or chills', () {
      final log = LochiaRecoveryLog(
        id: 'l_02',
        recordedAt: DateTime.utc(2026, 8, 1),
        hasFeverOrChills: true,
      );
      expect(log.hasRedFlags, isTrue);
    });

    test('hasRedFlags flags heavy bleeding', () {
      final log = LochiaRecoveryLog(
        id: 'l_03',
        recordedAt: DateTime.utc(2026, 8, 1),
        flow: 'heavy',
      );
      expect(log.hasRedFlags, isTrue);
    });

    test('hasRedFlags is false for normal recovery', () {
      final log = LochiaRecoveryLog(
        id: 'l_04',
        recordedAt: DateTime.utc(2026, 8, 1),
        stage: 'rubra',
        flow: 'moderate',
        hasLargeClots: false,
        painRating: 2,
        hasFeverOrChills: false,
      );
      expect(log.hasRedFlags, isFalse);
    });

    test('LochiaRecoveryLog JSON serialization round-trip', () {
      final log = LochiaRecoveryLog(
        id: 'l_05',
        recordedAt: DateTime.utc(2026, 8, 2, 9, 30),
        stage: 'serosa',
        flow: 'light',
        hasLargeClots: false,
        painRating: 1,
        incisionType: 'perineal_tear',
        incisionHealing: 'healing_well',
        hasFeverOrChills: false,
        notes: 'Pain well controlled with cold packs.',
      );

      final json = log.toJson();
      final restored = LochiaRecoveryLog.fromJson(json);

      expect(restored.id, equals('l_05'));
      expect(restored.stage, equals('serosa'));
      expect(restored.flow, equals('light'));
      expect(restored.incisionType, equals('perineal_tear'));
      expect(restored.notes, equals('Pain well controlled with cold packs.'));
    });
  });

  group('NewbornFeedingLog & NewbornDiaperLog', () {
    test('NewbornFeedingLog methodLabel formats nicely', () {
      final breast = NewbornFeedingLog(
        id: 'feed_1',
        recordedAt: DateTime.now(),
        method: 'breast_both',
        durationMinutes: 20,
      );
      expect(breast.methodLabel, equals('Breast (Both sides)'));

      final bottle = NewbornFeedingLog(
        id: 'feed_2',
        recordedAt: DateTime.now(),
        method: 'bottle_breastmilk',
        volumeMl: 60,
      );
      expect(bottle.methodLabel, equals('Bottle (Pumped Milk)'));
    });

    test('NewbornDiaperLog typeLabel and colorLabel format nicely', () {
      final diaper = NewbornDiaperLog(
        id: 'd_1',
        recordedAt: DateTime.now(),
        type: 'both',
        color: 'mustard_yellow',
      );
      expect(diaper.typeLabel, equals('Both (Wet & Dirty)'));
      expect(diaper.colorLabel, contains('Mustard Yellow'));
    });
  });
}
