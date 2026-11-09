/// Per-week pregnancy milestone data for the MatCare baby card.
///
/// Each entry covers a single week (4-40) with size comparison,
/// approximate measurements and 3 organ/sensory development highlights.
library;

class WeeklyMilestone {
  const WeeklyMilestone({
    required this.week,
    required this.emoji,
    required this.sizeComparison,
    required this.lengthCm,
    required this.weightG,
    required this.highlights,
  });

  final int week;

  /// Fruit / object emoji shown in the circle avatar.
  final String emoji;

  /// Plain-text size name, e.g. "avocado".
  final String sizeComparison;

  /// Crown-to-rump or crown-to-heel length in centimetres.
  final String lengthCm;

  /// Approximate weight in grams (or kg for later weeks).
  final String weightG;

  /// Three short bullet points about development this week.
  final List<String> highlights;
}

/// Full week-by-week map (weeks 4-40).
const Map<int, WeeklyMilestone> kWeeklyMilestones = {
  4: WeeklyMilestone(
    week: 4,
    emoji: '\u{1FAD8}',
    sizeComparison: 'poppy seed',
    lengthCm: '0.1 cm',
    weightG: '< 1 g',
    highlights: [
      'Implantation is complete; the placenta begins forming',
      'The neural tube that will become the brain & spinal cord is developing',
      'The amniotic sac is taking shape around your baby',
    ],
  ),
  5: WeeklyMilestone(
    week: 5,
    emoji: '\u{1F331}',
    sizeComparison: 'sesame seed',
    lengthCm: '0.2 cm',
    weightG: '< 1 g',
    highlights: [
      'The heart begins beating - roughly 110 times per minute',
      'Arm and leg buds are just emerging',
      'The brain divides into five distinct regions',
    ],
  ),
  6: WeeklyMilestone(
    week: 6,
    emoji: '\u{1FAD3}',
    sizeComparison: 'sweet pea',
    lengthCm: '0.5 cm',
    weightG: '< 1 g',
    highlights: [
      'Facial features - eye spots and tiny nostrils - start forming',
      'The liver, kidney and lung buds are beginning to develop',
      'Hand and foot paddle shapes are visible',
    ],
  ),
  7: WeeklyMilestone(
    week: 7,
    emoji: '\u{1FAD0}',
    sizeComparison: 'blueberry',
    lengthCm: '1.0 cm',
    weightG: '< 1 g',
    highlights: [
      'The jaw, cheeks and ears are developing rapidly',
      'The brain is growing about 100 new cells every minute',
      'Fingers and toes are starting to separate',
    ],
  ),
  8: WeeklyMilestone(
    week: 8,
    emoji: '\u{1FAD2}',
    sizeComparison: 'kidney bean',
    lengthCm: '1.6 cm',
    weightG: '1 g',
    highlights: [
      'All essential organs are present, though still very immature',
      'Your baby can move in the womb, though too small to feel',
      'Eyelids form and cover the still-developing eyes',
    ],
  ),
  9: WeeklyMilestone(
    week: 9,
    emoji: '\u{1F347}',
    sizeComparison: 'grape',
    lengthCm: '2.3 cm',
    weightG: '2 g',
    highlights: [
      'Teeth buds appear beneath the gum line',
      'External genitalia begin to differentiate',
      'The intestines loop into the umbilical cord temporarily',
    ],
  ),
  10: WeeklyMilestone(
    week: 10,
    emoji: '\u{1F353}',
    sizeComparison: 'strawberry',
    lengthCm: '3.1 cm',
    weightG: '4 g',
    highlights: [
      'Bone is starting to replace cartilage',
      'Tiny fingernails and toenails begin growing',
      'The diaphragm forms - hiccups may begin soon',
    ],
  ),
  11: WeeklyMilestone(
    week: 11,
    emoji: '\u{1F34F}',
    sizeComparison: 'fig',
    lengthCm: '4.1 cm',
    weightG: '7 g',
    highlights: [
      'Baby can open and close their fist',
      'The liver starts producing bile',
      'Hair follicles are forming across the skin',
    ],
  ),
  12: WeeklyMilestone(
    week: 12,
    emoji: '\u{1F34B}',
    sizeComparison: 'lime',
    lengthCm: '5.4 cm',
    weightG: '14 g',
    highlights: [
      'The reflexes are developing - baby may suck their thumb',
      'Kidneys start producing urine',
      'The face has fully human proportions now',
    ],
  ),
  13: WeeklyMilestone(
    week: 13,
    emoji: '\u{1FAD3}',
    sizeComparison: 'snap pea',
    lengthCm: '7.4 cm',
    weightG: '23 g',
    highlights: [
      'Fingerprints are forming - unique to your baby',
      'Vocal cords begin developing in the larynx',
      'The placenta takes over hormone production',
    ],
  ),
  14: WeeklyMilestone(
    week: 14,
    emoji: '\u{1F34B}',
    sizeComparison: 'lemon',
    lengthCm: '8.7 cm',
    weightG: '43 g',
    highlights: [
      'The thyroid gland is making hormones',
      'Baby can make facial expressions - frowning, squinting',
      'Lanugo (fine hair) covers the skin for warmth',
    ],
  ),
  15: WeeklyMilestone(
    week: 15,
    emoji: '\u{1F34A}',
    sizeComparison: 'orange',
    lengthCm: '10.1 cm',
    weightG: '70 g',
    highlights: [
      'Taste buds are forming on the tongue',
      'Baby can sense light even through closed eyelids',
      'The ears are nearly in final position - hearing may begin',
    ],
  ),
  16: WeeklyMilestone(
    week: 16,
    emoji: '\u{1F951}',
    sizeComparison: 'avocado',
    lengthCm: '11.6 cm',
    weightG: '100 g',
    highlights: [
      'The skeletal system is ossifying rapidly',
      'Baby may respond to sounds from outside the womb',
      'Eyes can move beneath the eyelids',
    ],
  ),
  17: WeeklyMilestone(
    week: 17,
    emoji: '\u{1F350}',
    sizeComparison: 'pear',
    lengthCm: '13.0 cm',
    weightG: '140 g',
    highlights: [
      'Fat deposits begin forming under the skin',
      'The sweat glands are developing',
      'Baby is practicing swallowing amniotic fluid',
    ],
  ),
  18: WeeklyMilestone(
    week: 18,
    emoji: '\u{1FAD1}',
    sizeComparison: 'capsicum',
    lengthCm: '14.2 cm',
    weightG: '190 g',
    highlights: [
      'Myelin (nerve insulation) starts coating the nervous system',
      'Baby may be startled by loud noises',
      'You might feel first flutters of movement (quickening)',
    ],
  ),
  19: WeeklyMilestone(
    week: 19,
    emoji: '\u{1F96D}',
    sizeComparison: 'mango',
    lengthCm: '15.3 cm',
    weightG: '240 g',
    highlights: [
      'Vernix caseosa (waxy coating) protects the skin',
      'The sensory cortex is mapping taste, touch, smell, hearing and sight',
      'Girls: uterus and fallopian tubes are formed',
    ],
  ),
  20: WeeklyMilestone(
    week: 20,
    emoji: '\u{1F34C}',
    sizeComparison: 'banana',
    lengthCm: '25.6 cm',
    weightG: '300 g',
    highlights: [
      'Halfway there! Baby is now measured head-to-toe',
      'The digestive system is producing meconium',
      'Baby is sleeping in regular cycles of 20-30 minutes',
    ],
  ),
  21: WeeklyMilestone(
    week: 21,
    emoji: '\u{1F955}',
    sizeComparison: 'carrot',
    lengthCm: '26.7 cm',
    weightG: '360 g',
    highlights: [
      'Eyebrows and eyelids are fully developed',
      'Baby kicks and movements are getting stronger',
      'Bone marrow is producing blood cells',
    ],
  ),
  22: WeeklyMilestone(
    week: 22,
    emoji: '\u{1F33D}',
    sizeComparison: 'corn',
    lengthCm: '27.8 cm',
    weightG: '430 g',
    highlights: [
      'Eyelids and brows are fully formed',
      'Baby can hear your heartbeat and voice clearly',
      'Grip strength is developing in tiny hands',
    ],
  ),
  23: WeeklyMilestone(
    week: 23,
    emoji: '\u{1F346}',
    sizeComparison: 'eggplant',
    lengthCm: '28.9 cm',
    weightG: '501 g',
    highlights: [
      'The lungs are producing surfactant for future breathing',
      'Baby can sense the difference between light and dark',
      'Rapid eye movement (REM) sleep begins',
    ],
  ),
  24: WeeklyMilestone(
    week: 24,
    emoji: '\u{1F33D}',
    sizeComparison: 'corn',
    lengthCm: '30.0 cm',
    weightG: '600 g',
    highlights: [
      'The inner ear is fully formed - balance and hearing are active',
      'The face is fully formed with eyebrows and eyelashes',
      'Viability milestone: lungs can function with medical support',
    ],
  ),
  25: WeeklyMilestone(
    week: 25,
    emoji: '\u{1F966}',
    sizeComparison: 'head of broccoli',
    lengthCm: '34.6 cm',
    weightG: '660 g',
    highlights: [
      'Nostrils begin to open - baby is practising breathing',
      'Fat stores are building under the skin',
      'Baby responds to music and familiar voices',
    ],
  ),
  26: WeeklyMilestone(
    week: 26,
    emoji: '\u{1F952}',
    sizeComparison: 'cucumber',
    lengthCm: '35.6 cm',
    weightG: '760 g',
    highlights: [
      'Eyes open for the first time - iris colour is forming',
      'The immune system is developing with help from you',
      'Brain wave activity is now similar to a newborn',
    ],
  ),
  27: WeeklyMilestone(
    week: 27,
    emoji: '\u{1FAD5}',
    sizeComparison: 'head of cauliflower',
    lengthCm: '36.6 cm',
    weightG: '875 g',
    highlights: [
      'The lungs can breathe air if born now, with support',
      'Baby hiccups more frequently as the diaphragm matures',
      'Sleep cycles include dream-like REM phases',
    ],
  ),
  28: WeeklyMilestone(
    week: 28,
    emoji: '\u{1F348}',
    sizeComparison: 'papaya',
    lengthCm: '37.6 cm',
    weightG: '1.0 kg',
    highlights: [
      'Baby can blink and may have eyelashes',
      'The brain is growing more complex folds and grooves',
      'Bone marrow fully takes over blood cell production',
    ],
  ),
  29: WeeklyMilestone(
    week: 29,
    emoji: '\u{1F9C0}',
    sizeComparison: 'butternut squash',
    lengthCm: '38.6 cm',
    weightG: '1.15 kg',
    highlights: [
      'Baby can taste, smell, see and hear',
      'The skull bones are still soft and flexible for birth',
      'Muscles and lungs are maturing rapidly',
    ],
  ),
  30: WeeklyMilestone(
    week: 30,
    emoji: '\u{1F96C}',
    sizeComparison: 'head of cabbage',
    lengthCm: '39.9 cm',
    weightG: '1.3 kg',
    highlights: [
      'The brain can now regulate body temperature',
      'Lanugo hair is starting to disappear',
      'Red blood cells are now formed in bone marrow',
    ],
  ),
  31: WeeklyMilestone(
    week: 31,
    emoji: '\u{1F965}',
    sizeComparison: 'coconut',
    lengthCm: '41.1 cm',
    weightG: '1.5 kg',
    highlights: [
      'The lungs are nearly mature',
      'Baby is gaining about 220 g every week now',
      'Pupils can dilate and contract in response to light',
    ],
  ),
  32: WeeklyMilestone(
    week: 32,
    emoji: '\u{1F9C5}',
    sizeComparison: 'jicama',
    lengthCm: '42.4 cm',
    weightG: '1.7 kg',
    highlights: [
      'Most babies settle into a head-down position',
      'Baby is practising breathing movements 30-40% of the time',
      'Toenails and fingernails have fully grown in',
    ],
  ),
  33: WeeklyMilestone(
    week: 33,
    emoji: '\u{1F34D}',
    sizeComparison: 'pineapple',
    lengthCm: '43.7 cm',
    weightG: '1.9 kg',
    highlights: [
      'Bones are hardening but skull remains flexible',
      'The immune system is receiving antibodies from you',
      'All senses are functioning and practising',
    ],
  ),
  34: WeeklyMilestone(
    week: 34,
    emoji: '\u{1F34D}',
    sizeComparison: 'pineapple',
    lengthCm: '45.0 cm',
    weightG: '2.1 kg',
    highlights: [
      'The central nervous system is maturing rapidly',
      'Baby can coordinate sucking and swallowing',
      'Most fat is depositing in the cheeks and limbs',
    ],
  ),
  35: WeeklyMilestone(
    week: 35,
    emoji: '\u{1F348}',
    sizeComparison: 'honeydew melon',
    lengthCm: '46.2 cm',
    weightG: '2.4 kg',
    highlights: [
      'The kidneys are fully developed',
      'The liver can process some waste products',
      'Hearing is as sharp as it will be at birth',
    ],
  ),
  36: WeeklyMilestone(
    week: 36,
    emoji: '\u{1F383}',
    sizeComparison: 'romaine lettuce',
    lengthCm: '47.4 cm',
    weightG: '2.6 kg',
    highlights: [
      'Most babies are in the head-down (cephalic) position',
      'Baby is shedding vernix and lanugo',
      'Cheeks are chubby as the last fat stores build',
    ],
  ),
  37: WeeklyMilestone(
    week: 37,
    emoji: '\u{1F96C}',
    sizeComparison: 'bunch of Swiss chard',
    lengthCm: '48.6 cm',
    weightG: '2.9 kg',
    highlights: [
      'Baby is considered "early term" this week',
      'The grasp reflex is strong enough to hold your finger',
      'The digestive tract is fully ready for milk',
    ],
  ),
  38: WeeklyMilestone(
    week: 38,
    emoji: '\u{1F33F}',
    sizeComparison: 'leek',
    lengthCm: '49.8 cm',
    weightG: '3.1 kg',
    highlights: [
      'The brain continues growing - 30% more growth after birth',
      'Lanugo has almost fully disappeared',
      'Baby is practising breathing by inhaling amniotic fluid',
    ],
  ),
  39: WeeklyMilestone(
    week: 39,
    emoji: '\u{1F383}',
    sizeComparison: 'small watermelon',
    lengthCm: '50.7 cm',
    weightG: '3.3 kg',
    highlights: [
      'Surfactant production is at peak - lungs are ready',
      'The umbilical cord continues delivering oxygen and nutrients',
      'Baby may have a full head of hair by now',
    ],
  ),
  40: WeeklyMilestone(
    week: 40,
    emoji: '\u{1F383}',
    sizeComparison: 'small pumpkin',
    lengthCm: '51.5 cm',
    weightG: '3.5 kg',
    highlights: [
      'Baby is full term and ready to meet you!',
      'All organs are mature and functioning',
      'The skull will mould slightly to fit through the birth canal',
    ],
  ),
};

/// Returns the milestone for [week], clamped to 4-40.
WeeklyMilestone milestoneForWeek(int week) {
  final clamped = week.clamp(4, 40);
  return kWeeklyMilestones[clamped] ?? kWeeklyMilestones[40]!;
}
