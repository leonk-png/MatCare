import '../models/prenatal_clinical_test.dart';

/// Clinical prenatal test and screening reference dataset.
/// Based on ACOG, NHS, and CDC routine prenatal guidelines.
class PrenatalClinicalTestsData {
  PrenatalClinicalTestsData._();

  static const List<PrenatalClinicalTest> allTests = [
    // ═══════════════════════════════════════════════════════════════════════════
    // FIRST TRIMESTER (Weeks 1–13)
    // ═══════════════════════════════════════════════════════════════════════════
    PrenatalClinicalTest(
      id: 'initial_booking_labs',
      title: 'Initial Prenatal Booking & Baseline Labs',
      shortDescription: 'Comprehensive baseline blood work, urine culture, and medical history.',
      clinicalRationale: 'Confirms pregnancy viability, identifies pre-existing conditions, establishes baseline blood pressure, and screens for asymptomatic bacteriuria to prevent pyelonephritis.',
      weekStart: 6,
      weekEnd: 10,
      trimester: PrenatalTrimester.first,
      isKeyMilestone: true,
      whatToExpect: 'Blood draw and urine sample. Tests include Complete Blood Count (CBC), Blood Type & Rh status, Rubella immunity, Syphilis, Hepatitis B, and HIV screening.',
      questionsForDoctor: [
        'Which prenatal vitamins are recommended for my diet?',
        'Are my baseline blood pressure and iron levels within normal range?',
        'What over-the-counter medications are safe for nausea and headaches?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'nipt_cfdna_screening',
      title: 'NIPT / First Trimester Chromosomal Screening',
      shortDescription: 'Non-Invasive Prenatal Testing via maternal blood to screen for chromosomal conditions.',
      clinicalRationale: 'Analyzes cell-free fetal DNA circulating in maternal blood to assess probability of Trisomy 21 (Down syndrome), Trisomy 18 (Edwards), and Trisomy 13 (Patau) with >99% detection rate.',
      weekStart: 10,
      weekEnd: 13,
      trimester: PrenatalTrimester.first,
      isKeyMilestone: true,
      whatToExpect: 'Simple maternal venous blood draw with no fasting required. Optional screening for baby’s chromosomal sex. Results usually return within 5–10 business days.',
      questionsForDoctor: [
        'What is the turnaround time for my NIPT results?',
        'Does my insurance cover cell-free DNA screening?',
        'If results show elevated risk, what diagnostic follow-up is recommended?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'dating_nt_ultrasound',
      title: 'Dating Ultrasound & Nuchal Translucency (NT) Scan',
      shortDescription: 'First trimester ultrasound measuring crown-rump length and fluid at the back of baby’s neck.',
      clinicalRationale: 'Establishes most accurate estimated due date (EDD), checks heartbeat, confirms singleton vs multiple pregnancy, and evaluates nuchal translucency fluid thickness as a screening marker.',
      weekStart: 11,
      weekEnd: 13,
      trimester: PrenatalTrimester.first,
      isKeyMilestone: true,
      whatToExpect: 'Abdominal or transvaginal ultrasound. You may be asked to come with a full bladder to lift the uterus for clearer imaging.',
      questionsForDoctor: [
        'Is my estimated due date confirmed by the crown-to-rump measurement?',
        'Is the nuchal translucency measurement within the typical range (<3.0 mm)?',
      ],
    ),

    // ═══════════════════════════════════════════════════════════════════════════
    // SECOND TRIMESTER (Weeks 14–27)
    // ═══════════════════════════════════════════════════════════════════════════
    PrenatalClinicalTest(
      id: 'quad_screen_afp',
      title: 'Maternal Serum Quad Screen / AFP',
      shortDescription: 'Second-trimester blood test evaluating alpha-fetoprotein (AFP) and hormone markers.',
      clinicalRationale: 'Screens for open neural tube defects (such as Spina bifida and anencephaly) and abdominal wall defects that ultrasound alone might not capture early.',
      weekStart: 15,
      weekEnd: 20,
      trimester: PrenatalTrimester.second,
      isKeyMilestone: false,
      whatToExpect: 'Standard blood draw measuring AFP, hCG, unconjugated estriol, and inhibin-A. Most accurate when drawn between weeks 16 and 18.',
      questionsForDoctor: [
        'Do I need the Quad Screen if my first trimester NIPT was low risk?',
        'What does an abnormal AFP level signify?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'anatomy_scan_level2',
      title: 'Detailed Anatomy Scan (Level II Ultrasound)',
      shortDescription: 'Comprehensive head-to-toe structural survey of baby and placenta.',
      clinicalRationale: 'Examines fetal brain ventricles, 4-chamber heart anatomy, spine, stomach, kidneys, limbs, facial profile, umbilical cord (3 vessels), amniotic fluid index, and placental location.',
      weekStart: 18,
      weekEnd: 22,
      trimester: PrenatalTrimester.second,
      isKeyMilestone: true,
      whatToExpect: 'In-depth abdominal ultrasound lasting 30–60 minutes. You get to see detailed moving images of your baby and can confirm biological sex if desired.',
      questionsForDoctor: [
        'Where is my placenta located (anterior vs posterior, any signs of placenta previa)?',
        'Are the fluid levels and umbilical cord blood vessels normal?',
        'Is fetal growth tracking symmetrically along gestational age percentiles?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'glucose_tolerance_test',
      title: 'Gestational Diabetes Glucose Screening (OGTT)',
      shortDescription: '1-hour glucose challenge test to screen for gestational diabetes mellitus (GDM).',
      clinicalRationale: 'Placental hormones peak in the late second trimester causing insulin resistance. Detecting and managing GDM prevents macrosomia (excessive fetal growth), polyhydramnios, and birth complications.',
      weekStart: 24,
      weekEnd: 28,
      trimester: PrenatalTrimester.second,
      isKeyMilestone: true,
      whatToExpect: 'You drink a 50g glucose beverage (Glucola) within 5 minutes, wait exactly 1 hour, and have blood drawn. If value is ≥140 mg/dL (7.8 mmol/L), a diagnostic 3-hour fasting test is scheduled.',
      questionsForDoctor: [
        'Do I need to fast before the 1-hour test or can I eat protein beforehand?',
        'What is your clinic’s threshold for passing the 1-hour screen?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'rh_antibody_rhogam',
      title: 'Rh Antibody Screen & Rhogam Injection',
      shortDescription: 'Antibody titer screen and prophylactic Rh immunoglobulin for Rh-negative mothers.',
      clinicalRationale: 'If mother is Rh-negative (A-, B-, AB-, O-), fetal Rh-positive red cells can enter maternal circulation. Rhogam injection prevents maternal antibody sensitization and hemolytic disease in future pregnancies.',
      weekStart: 24,
      weekEnd: 28,
      trimester: PrenatalTrimester.second,
      isKeyMilestone: true,
      whatToExpect: 'Blood test checks for existing antibodies. If negative, an intramuscular Rhogam (anti-D) injection is administered in the arm or buttocks at around 28 weeks.',
      questionsForDoctor: [
        'Has my Rh antibody screen remained negative?',
        'When will my prophylactic Rhogam shot be administered?',
        'Will I need another dose after delivery if baby is Rh-positive?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'repeat_cbc_anemia',
      title: 'Repeat CBC for Gestational Anemia',
      shortDescription: 'Hemoglobin and hematocrit blood count check for physiological anemia of pregnancy.',
      clinicalRationale: 'Maternal plasma volume expands by ~50%, diluting red blood cells. Severe iron-deficiency anemia increases risk of preterm birth, low birth weight, and postpartum hemorrhage.',
      weekStart: 24,
      weekEnd: 28,
      trimester: PrenatalTrimester.second,
      isKeyMilestone: false,
      whatToExpect: 'Drawn alongside the glucose challenge test with the same needle prick.',
      questionsForDoctor: [
        'Are my ferritin and hemoglobin levels high enough, or do I need an iron supplement?',
        'How can I maximize iron absorption without worsening constipation?',
      ],
    ),

    // ═══════════════════════════════════════════════════════════════════════════
    // THIRD TRIMESTER (Weeks 28–40+)
    // ═══════════════════════════════════════════════════════════════════════════
    PrenatalClinicalTest(
      id: 'tdap_vaccination',
      title: 'Tdap Vaccine (Pertussis / Whooping Cough)',
      shortDescription: 'Maternal immunization providing passive newborn immunity against whooping cough.',
      clinicalRationale: 'Transfers high levels of protective maternal antibodies across the placenta so baby is protected during the vulnerable first 2 months before their own infant shots.',
      weekStart: 28,
      weekEnd: 32,
      trimester: PrenatalTrimester.third,
      isKeyMilestone: true,
      whatToExpect: 'Single intramuscular injection in the upper arm. Safe, CDC-recommended for every pregnancy regardless of prior vaccination history.',
      questionsForDoctor: [
        'When should my partner, grandparents, and caregivers receive their Tdap booster?',
        'Are there any side effects to watch for?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'fetal_growth_presentation',
      title: 'Fetal Growth & Presentation Check',
      shortDescription: 'Evaluation of fundal height, Leopold’s maneuvers, and fetal lie (head-down vs breech).',
      clinicalRationale: 'Verifies fundal height matches gestational weeks (±2 cm). If discrepancy is found, follow-up ultrasound assesses intrauterine growth restriction (IUGR) or macrosomia.',
      weekStart: 32,
      weekEnd: 36,
      trimester: PrenatalTrimester.third,
      isKeyMilestone: false,
      whatToExpect: 'Physical measurement using paper tape from pubic bone to top of uterus, followed by external abdominal palpation and Doppler fetal heart tone check.',
      questionsForDoctor: [
        'Is baby currently in the cephalic (head-down) position?',
        'Does my fundal height measurement match my current week?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'group_b_strep_gbs',
      title: 'Group B Streptococcus (GBS) Swab',
      shortDescription: 'Screening for Group B Strep colonization in the lower genital and rectal tract.',
      clinicalRationale: 'GBS is harmless normal flora in 25% of healthy women, but during vaginal delivery it can pass to the neonate causing early-onset sepsis, pneumonia, or meningitis.',
      weekStart: 35,
      weekEnd: 37,
      trimester: PrenatalTrimester.third,
      isKeyMilestone: true,
      whatToExpect: 'Quick, painless swab of lower vagina and rectum by clinician or self-collected. If positive, intravenous penicillin/ampicillin is given during active labor.',
      questionsForDoctor: [
        'How will my labor care plan adjust if I test positive for GBS?',
        'Do I need antibiotics if having a scheduled planned Cesarean delivery with intact membranes?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'birth_plan_review',
      title: 'Birth Plan & Hospital Bag Review',
      shortDescription: 'Aligning labor preferences, pain management, and newborn care with your care team.',
      clinicalRationale: 'Ensures mother, partner, and hospital staff are synchronized on labor goals (delayed cord clamping, skin-to-skin, epidural, pediatric care, emergency C-section consent).',
      weekStart: 35,
      weekEnd: 37,
      trimester: PrenatalTrimester.third,
      isKeyMilestone: true,
      whatToExpect: 'Discussion during regular prenatal checkup. Review your printed birth plan, confirm hospital pre-registration, and verify pediatrician selection.',
      questionsForDoctor: [
        'What symptoms indicate I should head to Labor & Delivery (e.g. 5-1-1 rule, water breaking)?',
        'Who is on call when my labor starts?',
        'What are the unit policies on support persons and wireless telemetry monitoring?',
      ],
    ),
    PrenatalClinicalTest(
      id: 'term_cervical_nst',
      title: 'Full Term Cervical Check & Fetal Well-Being (NST)',
      shortDescription: 'Cervical dilation/effacement assessment and non-stress testing if indicated.',
      clinicalRationale: 'Assesses cervical readiness (Bishop score) and monitors fetal heart rate reactivity and placental reserve as due date approaches.',
      weekStart: 38,
      weekEnd: 41,
      trimester: PrenatalTrimester.third,
      isKeyMilestone: false,
      whatToExpect: 'Optional digital vaginal exam to check dilation and station. Membrane sweep may be offered if appropriate and consented.',
      questionsForDoctor: [
        'What is your protocol for post-date pregnancies (e.g. at 41 weeks)?',
        'What non-pharmacological induction options are available?',
      ],
    ),
  ];

  /// Tests that are currently due or recommended for a given gestational week.
  static List<PrenatalClinicalTest> getTestsForWeek(int week) {
    return allTests.where((t) => t.isDueInWeek(week)).toList();
  }

  /// Tests coming up within the next 4 weeks.
  static List<PrenatalClinicalTest> getUpcomingTests(int currentWeek) {
    return allTests
        .where((t) => t.weekStart > currentWeek && t.weekStart <= currentWeek + 4)
        .toList();
  }

  /// Tests belonging to a specific trimester.
  static List<PrenatalClinicalTest> getTestsForTrimester(PrenatalTrimester trimester) {
    return allTests.where((t) => t.trimester == trimester).toList();
  }
}
