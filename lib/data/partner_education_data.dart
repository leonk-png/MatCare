/// Curated pregnancy education, partner tips, and trimester guidance
/// for the Partner Participation & Education experience.
class PartnerSupportTip {
  const PartnerSupportTip({
    required this.title,
    required this.description,
    required this.trimester,
    required this.category,
  });

  final String title;
  final String description;
  final int trimester; // 1, 2, or 3 (0 = all)
  final String category;
}

class TrimesterPartnerGuide {
  const TrimesterPartnerGuide({
    required this.trimester,
    required this.title,
    required this.weeksRange,
    required this.summary,
    required this.whatToExpect,
    required this.howToSupport,
  });

  final int trimester;
  final String title;
  final String weeksRange;
  final String summary;
  final List<String> whatToExpect;
  final List<String> howToSupport;
}

const List<PartnerSupportTip> kPartnerSupportTips = [
  PartnerSupportTip(
    title: 'Keep water & light snacks within reach',
    description:
        'Morning sickness and fatigue can hit at any hour. Having crackers, ginger tea, and cold water nearby helps ease nausea.',
    trimester: 1,
    category: 'Daily Care',
  ),
  PartnerSupportTip(
    title: 'Attend the first antenatal booking visit together',
    description:
        'Take notes during the ultrasound and blood-work discussion so she can focus on speaking with her clinician.',
    trimester: 1,
    category: 'Appointments',
  ),
  PartnerSupportTip(
    title: 'Share household & heavy lifting duties',
    description:
        'Taking over tiring chores gives her extra rest while her body builds the placenta and increases blood volume.',
    trimester: 1,
    category: 'Practical Support',
  ),
  PartnerSupportTip(
    title: 'Go on gentle evening walks together',
    description:
        'A 20-minute walk improves circulation, eases back stiffness, and gives you both quiet time to talk about baby plans.',
    trimester: 2,
    category: 'Wellbeing',
  ),
  PartnerSupportTip(
    title: 'Feel for baby kicks together',
    description:
        'Around weeks 18–24, fetal movements become clearer. Spending a calm moment with your hand on her belly builds bonding.',
    trimester: 2,
    category: 'Bonding',
  ),
  PartnerSupportTip(
    title: 'Review the birth plan & hospital route',
    description:
        'Know the fastest route to the clinic, parking/drop-off points, and emergency contact numbers ahead of time.',
    trimester: 3,
    category: 'Birth Prep',
  ),
  PartnerSupportTip(
    title: 'Pack the hospital bag & keep documents ready',
    description:
        'Keep antenatal cards, IDs, comfy clothes, and baby essentials packed by week 35 so you are ready at a moment’s notice.',
    trimester: 3,
    category: 'Birth Prep',
  ),
  PartnerSupportTip(
    title: 'Watch for warning signs & encourage rest',
    description:
        'If she mentions severe headaches, blurred vision, sudden swelling, or reduced baby movements, help contact her clinic promptly.',
    trimester: 0,
    category: 'Safety',
  ),
];

const List<String> kAppointmentPrepChecklist = [
  'Bring her antenatal clinic card, recent lab results, and medication list.',
  'Write down 2–3 questions beforehand (e.g. nutrition, sleep, warning signs).',
  'Note any new symptoms, blood pressure readings, or baby movement changes.',
  'Confirm the clinic location and arrive 15 minutes early.',
  'After the visit, help note the next appointment date and any follow-up tests.',
];

const List<TrimesterPartnerGuide> kTrimesterGuides = [
  TrimesterPartnerGuide(
    trimester: 1,
    title: 'First Trimester',
    weeksRange: 'Weeks 1 – 13',
    summary:
        'Rapid hormonal changes and early organ development often bring fatigue, nausea, and heightened emotions.',
    whatToExpect: [
      'Morning sickness, food aversions, and strong sense of smell.',
      'Deep tiredness as blood volume and progesterone rise.',
      'First antenatal booking visit, blood tests, and dating scan.',
    ],
    howToSupport: [
      'Be patient with mood shifts and sudden food preferences.',
      'Handle cooking or strong-smelling chores when nausea is high.',
      'Remind her gently about prenatal vitamins (folic acid & iron).',
    ],
  ),
  TrimesterPartnerGuide(
    trimester: 2,
    title: 'Second Trimester',
    weeksRange: 'Weeks 14 – 27',
    summary:
        'Energy often improves and the baby bump becomes visible. First kicks and the 20-week anatomy scan are major milestones.',
    whatToExpect: [
      'First noticeable baby movements (quickening) around weeks 18–22.',
      'Mid-pregnancy anomaly scan and routine blood pressure checks.',
      'Possible lower-back ache or leg cramps as the baby grows.',
    ],
    howToSupport: [
      'Join the anatomy ultrasound if possible and celebrate milestones.',
      'Offer gentle back or foot massages before bedtime.',
      'Start planning baby essentials and antenatal classes together.',
    ],
  ),
  TrimesterPartnerGuide(
    trimester: 3,
    title: 'Third Trimester',
    weeksRange: 'Weeks 28 – 40',
    summary:
        'The baby gains weight rapidly and prepares for birth. Sleep can be harder and antenatal visits become more frequent.',
    whatToExpect: [
      'More frequent antenatal checkups (every 2 weeks, then weekly).',
      'Braxton Hicks practice contractions, heartburn, and shortness of breath.',
      'Final preparations for delivery, newborn care, and postpartum support.',
    ],
    howToSupport: [
      'Keep the hospital bag packed and emergency numbers saved.',
      'Help with pillows and sleep comfort, and take over heavy tasks.',
      'Learn the signs of labor and preeclampsia warning symptoms.',
    ],
  ),
];

List<PartnerSupportTip> tipsForWeek(int week) {
  final trimester = week <= 13 ? 1 : (week <= 27 ? 2 : 3);
  return kPartnerSupportTips
      .where((t) => t.trimester == trimester || t.trimester == 0)
      .toList();
}
