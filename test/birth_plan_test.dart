import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_2/models/birth_plan_model.dart';
import 'package:flutter_application_2/services/birth_plan_pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BirthPlan Model & Serialization', () {
    test('BirthPlan.defaults() initializes with sensible evidence-based defaults', () {
      final plan = BirthPlan.defaults();

      expect(plan.birthSetting, equals('hospital'));
      expect(plan.painPhilosophy, equals('open_minded'));
      expect(plan.immediateSkinToSkin, isTrue);
      expect(plan.cordClamping, equals('delayed_pulsating'));
      expect(plan.cordCutBy, equals('partner'));
      expect(plan.roomingIn247, isTrue);
      expect(plan.noPacifiersOrFormulaWithoutConsent, isTrue);
      expect(plan.partnerInOperatingRoom, isTrue);
      expect(plan.clearOrLoweredDrape, isTrue);
      expect(plan.skinToSkinInOrIfStable, isTrue);
    });

    test('toJson produces all expected fields', () {
      final plan = BirthPlan(
        motherName: 'Sarah Jenkins',
        partnerOrSupport: 'David Jenkins',
        providerName: 'Dr. Jane Smith, MD',
        facilityName: 'Mercy Maternity Hospital',
        estimatedDueDate: '14 Oct 2026',
        bloodType: 'O+',
        isGbsPositive: false,
        birthSetting: 'hospital',
        atmospherePreferences: const ['dim_lights', 'play_music'],
        mobilityPreferences: const ['walking', 'birthing_ball'],
        fetalMonitoring: 'intermittent',
        painPhilosophy: 'unmedicated',
        comfortTechniques: const ['breathing', 'massage'],
        medicalPainRelief: const ['nitrous_oxide'],
        pushingPositions: const ['instinctive', 'hands_and_knees'],
        pushingStyle: 'spontaneous',
        perinealSupport: true,
        episiotomyPreference: 'avoid_unless_emergency',
        cordClamping: 'delayed_pulsating',
        cordCutBy: 'partner',
        immediateSkinToSkin: true,
        firstFeedingChoice: 'breastfeeding_immediate',
        vitaminKPreference: 'injection',
        eyeOintmentPreference: 'delay_one_hour',
        hepBPreference: 'at_birth',
        newbornBathTiming: 'delay_24h_plus',
        specialWishes: 'Please dim lights upon delivery and protect golden hour.',
        updatedAt: DateTime.utc(2026, 8, 1, 14, 0),
      );

      final json = plan.toJson();
      expect(json['motherName'], equals('Sarah Jenkins'));
      expect(json['partnerOrSupport'], equals('David Jenkins'));
      expect(json['providerName'], equals('Dr. Jane Smith, MD'));
      expect(json['facilityName'], equals('Mercy Maternity Hospital'));
      expect(json['estimatedDueDate'], equals('14 Oct 2026'));
      expect(json['bloodType'], equals('O+'));
      expect(json['isGbsPositive'], isFalse);
      expect(json['birthSetting'], equals('hospital'));
      expect(json['painPhilosophy'], equals('unmedicated'));
      expect(json['specialWishes'], contains('golden hour'));
    });

    test('fromJson -> toJson round-trip preserves all preferences', () {
      final original = BirthPlan(
        motherName: 'Amina Kimani',
        partnerOrSupport: 'Juma Kimani',
        birthSetting: 'birth_center',
        painPhilosophy: 'unmedicated',
        comfortTechniques: const ['hydrotherapy', 'massage', 'tens_machine'],
        medicalPainRelief: const ['nitrous_oxide'],
        pushingPositions: const ['squatting', 'birthing_stool'],
        cordClamping: 'delayed_60s',
        cordCutBy: 'mother',
        newbornBathTiming: 'delay_24h_plus',
        specialWishes: 'Delayed cord clamping and immediate latch.',
        updatedAt: DateTime.utc(2026, 9, 15, 11, 20),
      );

      final json = original.toJson();
      final restored = BirthPlan.fromJson(json);

      expect(restored.motherName, equals(original.motherName));
      expect(restored.partnerOrSupport, equals(original.partnerOrSupport));
      expect(restored.birthSetting, equals(original.birthSetting));
      expect(restored.painPhilosophy, equals(original.painPhilosophy));
      expect(restored.comfortTechniques, equals(original.comfortTechniques));
      expect(restored.pushingPositions, equals(original.pushingPositions));
      expect(restored.cordClamping, equals(original.cordClamping));
      expect(restored.cordCutBy, equals(original.cordCutBy));
      expect(restored.specialWishes, equals(original.specialWishes));
    });

    test('copyWith updates specific properties without modifying others', () {
      final base = BirthPlan.defaults();
      final updated = base.copyWith(
        motherName: 'Elena Rostova',
        painPhilosophy: 'epidural_preferred',
        mirrorForCrowning: true,
      );

      expect(updated.motherName, equals('Elena Rostova'));
      expect(updated.painPhilosophy, equals('epidural_preferred'));
      expect(updated.mirrorForCrowning, isTrue);
      // Unmodified properties should remain
      expect(updated.immediateSkinToSkin, equals(base.immediateSkinToSkin));
      expect(updated.birthSetting, equals(base.birthSetting));
    });
  });

  group('BirthPlanLabels display helpers', () {
    test('formats birth settings accurately', () {
      expect(BirthPlanLabels.birthSetting('hospital'), equals('Hospital L&D'));
      expect(BirthPlanLabels.birthSetting('birth_center'), equals('Birth Center'));
      expect(BirthPlanLabels.birthSetting('home'), equals('Home Birth'));
    });

    test('formats pain philosophies accurately', () {
      expect(BirthPlanLabels.painPhilosophy('unmedicated'), contains('Natural'));
      expect(BirthPlanLabels.painPhilosophy('open_minded'), contains('Open-Minded'));
      expect(BirthPlanLabels.painPhilosophy('epidural_preferred'), contains('Epidural Planned'));
    });

    test('formats cord clamping options accurately', () {
      expect(BirthPlanLabels.cordClamping('delayed_pulsating'), contains('Stops Pulsating'));
      expect(BirthPlanLabels.cordClamping('delayed_60s'), contains('60 seconds'));
    });

    test('formats newborn procedures accurately', () {
      expect(BirthPlanLabels.procedurePreference('delay_24h_plus'), contains('Delay 24+ Hours'));
      expect(BirthPlanLabels.procedurePreference('delay_one_hour'), contains('Delay 1 Hour'));
      expect(BirthPlanLabels.procedurePreference('injection'), contains('Injection'));
    });
  });

  group('BirthPlanPdfService PDF Generation', () {
    test('generatePdfBytes produces valid, non-empty PDF document bytes', () async {
      final plan = BirthPlan(
        motherName: 'Maya Lin',
        partnerOrSupport: 'Kenji Lin',
        providerName: 'Midwife Sarah',
        facilityName: 'University Hospital',
        estimatedDueDate: '20 Nov 2026',
        bloodType: 'A+',
        isGbsPositive: false,
        specialWishes: 'Skin-to-skin golden hour, please keep room quiet.',
        updatedAt: DateTime.now(),
      );

      final bytes = await BirthPlanPdfService.generatePdfBytes(plan);
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(1000));
      // PDF documents begin with the '%PDF' magic header
      final header = String.fromCharCodes(bytes.take(4));
      expect(header, equals('%PDF'));
    });
  });
}
