import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/ai_build_config.dart';
import '../data/weekly_milestones.dart';
import 'clerk_auth_service.dart';
import 'worker_api_client.dart';

/// Base contract for MatCare AI assistants.
///
/// Can be fulfilled by:
/// 1. [WorkerAiAssistantService] - Authenticated Cloudflare Worker backend.
/// 2. [DirectGeminiAiAssistantService] - Direct Google Gemini Generative Language API.
/// 3. [DemoAiAssistantService] - Evidence-based local pregnancy knowledge base (offline & demo).
abstract class AiAssistantService {
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  });

  bool get sendsToExternalProvider => false;

  String get serviceName => 'MatCare AI';

  /// Picks the most capable service available based on configuration and connectivity.
  static AiAssistantService createBestService() {
    if (WorkerApiClient.isConfigured) {
      return WorkerAiAssistantService.fromAppConfig();
    }
    if (DirectGeminiAiAssistantService.isAvailable) {
      return DirectGeminiAiAssistantService.fromConfig();
    }
    return const DemoAiAssistantService();
  }

  /// Returns a live external Gemini service if configured, or null.
  static AiAssistantService? createLiveService() {
    if (WorkerApiClient.isConfigured) {
      return WorkerAiAssistantService.fromAppConfig();
    }
    if (DirectGeminiAiAssistantService.isAvailable) {
      return DirectGeminiAiAssistantService.fromConfig();
    }
    return null;
  }
}

class AiChatTurn {
  const AiChatTurn({required this.role, required this.text});
  final String role;
  final String text;
}

class AiAssistantReply {
  final String text;
  final bool needsUrgentCare;
  final List<String> followUps;

  const AiAssistantReply({
    required this.text,
    this.needsUrgentCare = false,
    this.followUps = const [],
  });
}

/// Direct client for Google's Gemini API (`v1beta/models/:generateContent`).
///
/// Provides fast, conversational maternal health education directly without
/// requiring server middleware when an API key is configured.
class DirectGeminiAiAssistantService implements AiAssistantService {
  DirectGeminiAiAssistantService({
    String? apiKey,
    String? model,
    http.Client? httpClient,
  }) : _apiKey = (apiKey ?? _envApiKey).trim(),
       _model = (model ?? _envModel).trim(),
       _httpClient = httpClient ?? http.Client();

  final String _apiKey;
  final String _model;
  final http.Client _httpClient;

  static const String _envApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: AiBuildConfig.defaultGeminiApiKey,
  );

  static const String _envModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: AiBuildConfig.defaultGeminiModel,
  );

  static bool get isAvailable => _envApiKey.trim().isNotEmpty;

  factory DirectGeminiAiAssistantService.fromConfig() =>
      DirectGeminiAiAssistantService();

  @override
  bool get sendsToExternalProvider => true;

  @override
  String get serviceName => 'Gemini';

  static const _systemInstruction =
      'You are MatCare AI, a maternal wellness educator providing evidence-based, compassionate pregnancy guidance. '
      'You write in a warm, grounded human voice that is clear, reassuring, and direct. '
      '\n\nVOICE AND WRITING RULES (ANTI-SLOP):'
      '\n1. Open directly with the answer. Never use throat-clearing openers or conversational filler '
      '("Certainly!", "Great question!", "Let\'s dive in", "Here is what you need to know:", "It turns out").'
      '\n2. Never use performative praise, condescending affirmations, or inflation '
      '("You\'ve got this mama!", "Let that sink in", "Full stop.", "rich tapestry", "incredible journey", "stands as a testament").'
      '\n3. Never leave chatbot residue ("I hope this helps!", "As an AI language model", "Feel free to ask").'
      '\n4. Vary sentence lengths naturally (8 to 20 words). Prefer clear conversational paragraphs over repetitive bullet listicles.'
      '\n5. Provide concrete, actionable advice grounded in established clinical practice. '
      '\n\nSAFETY BOUNDARIES (NON-NEGOTIABLE):'
      '\n1. You provide health education only, not clinical diagnoses, prescription advice, or interpretation of individual lab/ultrasound results.'
      '\n2. For any red-flag symptoms (vaginal bleeding, severe abdominal/chest pain, difficulty breathing, decreased or absent fetal movements, '
      'leaking fluid, or severe headaches with vision changes), immediately instruct the user to contact their maternity triage unit, '
      'midwife, or local emergency services without delay.'
      '\n3. Conclude with 1-2 concrete, practical questions the parent can ask their midwife or doctor at their next visit.';

  @override
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  }) async {
    // 1. Client-side urgent triage safety check
    final urgentCheck = DemoAiAssistantService.checkUrgent(message);
    if (urgentCheck != null) {
      return urgentCheck;
    }

    if (_apiKey.isEmpty) {
      throw const WorkerApiException(
        0,
        'GEMINI_KEY_MISSING',
        'Gemini API key is not configured. Switch to Offline Knowledge mode.',
      );
    }

    // Build context
    final promptWithContext = StringBuffer();
    if (pregnancyContext != null && pregnancyContext.isNotEmpty) {
      promptWithContext.writeln('[Gestational Profile & Context: $pregnancyContext]');
    }
    promptWithContext.write(message.trim());

    // Build Gemini contents
    final contents = <Map<String, dynamic>>[];
    for (final turn in _boundedHistory(history)) {
      contents.add({
        'role': turn.role == 'assistant' ? 'model' : 'user',
        'parts': [
          {'text': turn.text},
        ],
      });
    }
    contents.add({
      'role': 'user',
      'parts': [
        {'text': promptWithContext.toString()},
      ],
    });

    final endpoint = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    try {
      final response = await _httpClient
          .post(
            endpoint,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {
                    'text': (pregnancyContext != null && pregnancyContext.isNotEmpty)
                        ? '$_systemInstruction\n\nCURRENT MATERNAL & GESTATIONAL CONTEXT:\n$pregnancyContext\n(IMPORTANT: Tailor all guidance, risk assessment, and triage specifically to this gestational stage, blood type, and allergy profile.)'
                        : _systemInstruction,
                  },
                ],
              },
              'contents': contents,
              'generationConfig': {'maxOutputTokens': 800, 'temperature': 0.35},
            }),
          )
          .timeout(const Duration(seconds: 18));

      if (response.statusCode == 429) {
        throw const WorkerApiException(
          429,
          'AI_QUOTA_EXCEEDED',
          'MatCare AI is currently handling many requests. Please wait a moment and retry.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw WorkerApiException(
          response.statusCode,
          'GEMINI_ERROR',
          'MatCare AI could not generate a response (${response.statusCode}).',
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic> || data['candidates'] is! List) {
        throw const WorkerApiException(
          502,
          'INVALID_AI_RESPONSE',
          'Received an unreadable response from MatCare AI.',
        );
      }

      final candidates = data['candidates'] as List;
      if (candidates.isEmpty) {
        throw const WorkerApiException(
          502,
          'EMPTY_AI_RESPONSE',
          'No response generated. Please try asking again.',
        );
      }

      final candidate = candidates.first as Map<String, dynamic>;
      final content = candidate['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List?;
      final replyText =
          parts?.map((p) => p['text']?.toString() ?? '').join().trim() ?? '';

      if (replyText.isEmpty) {
        throw const WorkerApiException(
          502,
          'EMPTY_AI_RESPONSE',
          'MatCare AI could not form a response. Please try again.',
        );
      }

      return AiAssistantReply(
        text: replyText,
        followUps: _deriveFollowUps(message, replyText),
      );
    } catch (e) {
      if (e is WorkerApiException) rethrow;
      throw WorkerApiException(
        0,
        'NETWORK_ERROR',
        'Could not connect to MatCare AI: ${e.toString()}',
      );
    }
  }

  List<AiChatTurn> _boundedHistory(List<AiChatTurn> history) {
    final selected = <AiChatTurn>[];
    var chars = 0;
    for (final turn in history.reversed) {
      if (selected.length >= 8 || chars + turn.text.length > 5000) break;
      selected.add(turn);
      chars += turn.text.length;
    }
    return selected.reversed.toList();
  }

  List<String> _deriveFollowUps(String userMessage, String aiReply) {
    final query = userMessage.toLowerCase();
    if (query.contains('week') ||
        query.contains('month') ||
        query.contains('trimester')) {
      return const [
        'What symptoms are common right now?',
        'What should I ask at my next checkup?',
        'How big is my baby this week?',
      ];
    }
    if (query.contains('nausea') ||
        query.contains('sick') ||
        query.contains('fatigue') ||
        query.contains('pain')) {
      return const [
        'What safe comfort measures can I try at home?',
        'When should I contact my midwife about this?',
        'What foods might help?',
      ];
    }
    if (query.contains('food') ||
        query.contains('eat') ||
        query.contains('diet') ||
        query.contains('vitamin')) {
      return const [
        'What vitamins are most important right now?',
        'What foods should I avoid?',
        'How much water should I drink daily?',
      ];
    }
    if (query.contains('labor') ||
        query.contains('birth') ||
        query.contains('hospital') ||
        query.contains('pack')) {
      return const [
        'What should I pack in my hospital bag?',
        'How do I know if contractions are real?',
        'What is a birth preferences plan?',
      ];
    }
    return const [
      'What questions should I ask my doctor?',
      'Can you explain that more simply?',
      'What happens next in my pregnancy?',
    ];
  }
}

/// Cloudflare Worker backend AI service.
class WorkerAiAssistantService implements AiAssistantService {
  WorkerAiAssistantService({required this.client});
  final WorkerApiClient client;

  @override
  bool get sendsToExternalProvider => true;

  @override
  String get serviceName => 'MatCare Cloud AI';

  @override
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  }) async {
    final urgentCheck = DemoAiAssistantService.checkUrgent(message);
    if (urgentCheck != null) {
      return urgentCheck;
    }

    final data = await client.post<Map<String, dynamic>>(
      '/api/ai/chat',
      {
        'message': message,
        if (pregnancyContext != null && pregnancyContext.isNotEmpty)
          'pregnancyContext': pregnancyContext,
        'history': _recentContext(history)
            .map((turn) => {'role': turn.role, 'text': turn.text})
            .toList(),
      },
      (value) {
        if (value is! Map<String, dynamic> || value['reply'] is! String) {
          throw const FormatException('MatCare AI returned an invalid reply.');
        }
        return value;
      },
    );

    final rawFollowUps = data['followUps'];
    List<String> followUps = [];
    if (rawFollowUps is List) {
      followUps = rawFollowUps.map((e) => e.toString()).toList();
    } else {
      followUps = _deriveFollowUps(message);
    }

    return AiAssistantReply(
      text: data['reply'] as String,
      needsUrgentCare: data['urgent'] == true,
      followUps: followUps,
    );
  }

  List<AiChatTurn> _recentContext(List<AiChatTurn> history) {
    final selected = <AiChatTurn>[];
    var characters = 0;
    for (final turn in history.reversed) {
      if (selected.length == 10 || characters + turn.text.length > 6000) break;
      selected.add(turn);
      characters += turn.text.length;
    }
    return selected.reversed.toList();
  }

  List<String> _deriveFollowUps(String query) {
    return const [
      'What should I ask my care team?',
      'Can you explain that more simply?',
      'What comfort measures are safe?',
    ];
  }

  factory WorkerAiAssistantService.fromAppConfig() => WorkerAiAssistantService(
    client: WorkerApiClient(
      accessToken: () => ClerkAuthService.isAvailable
          ? ClerkAuthService().accessToken()
          : Future.value(null),
    ),
  );
}

/// Rich, evidence-based local maternal health education knowledge engine.
///
/// Works 100% offline without network calls or external APIs, providing
/// detailed, compassionate, medically sound answers for all pregnancy stages,
/// symptoms, nutrition, antenatal appointments, and labor prep.
class DemoAiAssistantService implements AiAssistantService {
  const DemoAiAssistantService();

  @override
  bool get sendsToExternalProvider => false;

  @override
  String get serviceName => 'Offline Knowledge';

  static const _urgentKeywords = [
    'bleeding',
    'blood',
    'severe pain',
    'intense pain',
    'unbearable pain',
    'chest pain',
    'trouble breathing',
    'cannot breathe',
    'hard to breathe',
    'faint',
    'passed out',
    'seizure',
    'convulsion',
    'reduced movement',
    'not moving',
    'no movement',
    'stopped moving',
    'haven\'t felt move',
    'water broke',
    'waters broke',
    'leaking fluid',
    'severe headache with vision',
    'blurred vision',
    'sudden swelling of face',
    'vaginal bleeding',
    'severe epigastric pain',
    'epigastric pain',
    'visual disturbances',
    'visual disturbance',
    'vision change',
    'vision changes',
    'leaking amniotic fluid',
    'amniotic fluid',
    'severe cramping',
  ];

  /// Safety triage for red-flag symptoms. Returns an urgent reply if detected.
  static AiAssistantReply? checkUrgent(String message) {
    final input = message.toLowerCase();
    for (final term in _urgentKeywords) {
      if (input.contains(term)) {
        return const AiAssistantReply(
          needsUrgentCare: true,
          text:
              '⚠️ **URGENT CARE NOTICE**\n\n'
              'Your symptoms could indicate a situation that requires immediate clinical evaluation. '
              'MatCare AI cannot safely evaluate urgent conditions.\n\n'
              '• **Please contact your maternity triage line, on-call midwife, or local emergency services right away.**\n'
              '• If you are able, inform someone near you so they can assist you in seeking immediate care.\n'
              '• Do not wait to see if the symptoms pass on their own.',
          followUps: [
            'What other warning signs should I watch for?',
            'How can I prepare for an emergency visit?',
            'What is routine antenatal care?',
          ],
        );
      }
    }
    return null;
  }

  @override
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final input = message.toLowerCase().trim();

    // 1. Safety triage check
    final urgent = checkUrgent(input);
    if (urgent != null) return urgent;

    // 2. Clinical decision boundary
    if (_isClinicalDecisionRequest(input)) {
      return const AiAssistantReply(
        text:
            'I cannot diagnose conditions, interpret personal ultrasound/lab results, or prescribe treatments or medications.\n\n'
            'Every pregnancy is unique, and decisions about medications, tests, and individual symptoms require your '
            'qualified midwife or obstetrician who knows your complete medical history.\n\n'
            'Here are constructive questions you can ask your healthcare provider:\n'
            '• "What do these specific test or scan numbers mean for my care plan?"\n'
            '• "Is this medication or supplement safe for my current trimester?"\n'
            '• "What symptoms should trigger a call to your on-call team?"',
        followUps: [
          'What questions should I ask my care team?',
          'What routine tests happen during pregnancy?',
          'What are normal pregnancy symptoms?',
        ],
      );
    }

    // 3. Week-specific milestones (e.g. "week 12", "week 20", "28 weeks")
    final weekMatch = RegExp(r'\b(?:week\s*(\d{1,2})|(\d{1,2})\s*weeks?)\b')
        .firstMatch(input);
    if (weekMatch != null) {
      final weekNum = int.tryParse(
        weekMatch.group(1) ?? weekMatch.group(2) ?? '',
      );
      if (weekNum != null && weekNum >= 4 && weekNum <= 40) {
        return _buildWeekMilestoneReply(weekNum);
      }
    }

    // 4. Welcome Prompt 1: Week 12 of pregnancy
    if (input.contains('week 12') || input.contains('12th week')) {
      return _buildWeekMilestoneReply(12);
    }

    // 5. Welcome Prompt 2: How baby develops during pregnancy
    if (input.contains('baby develop') ||
        input.contains('development during pregnancy') ||
        input.contains('stages of development')) {
      return const AiAssistantReply(
        text:
            'Fetal development spans three trimesters, each marked by distinct growth milestones:\n\n'
            '**First Trimester (Weeks 1–13): Organ Formation**\n'
            '• The heart begins beating around week 5 (~110 bpm).\n'
            '• Brain, spinal cord, and limb buds form in the opening weeks.\n'
            '• By week 12, all major organs, fingers, and facial features are present, and the fetus begins swallowing amniotic fluid.\n\n'
            '**Second Trimester (Weeks 14–27): Rapid Growth & Senses**\n'
            '• The fetus hears internal sounds, including your heartbeat and voice.\n'
            '• First movements ("quickening") are typically felt between weeks 18 and 22.\n'
            '• Eyelids open around week 26; sleep cycles and reflexes mature.\n\n'
            '**Third Trimester (Weeks 28–40): Maturation & Weight Gain**\n'
            '• Brain tissue and lung surfactant develop rapidly.\n'
            '• Fat deposits build to support body temperature regulation after birth.\n'
            '• The fetus typically settles into a head-down position in preparation for labor.',
        followUps: [
          'What happens during week 12 of pregnancy?',
          'When can I feel my baby kick?',
          'What happens in the third trimester?',
        ],
      );
    }

    // 6. Welcome Prompt 3: What is antenatal care
    if (input.contains('antenatal care') ||
        input.contains('prenatal care') ||
        input.contains('what is antenatal')) {
      return const AiAssistantReply(
        text:
            '**Antenatal (prenatal) care** is the planned medical care, screening, and education you receive '
            'throughout your pregnancy from midwives, obstetricians, and maternal health nurses.\n\n'
            'Key elements of antenatal care include:\n'
            '• **Regular checkups:** Tracking your blood pressure, urine, weight, and baby’s growth (fundal height).\n'
            '• **Screenings & tests:** Checking blood counts, blood type, iron levels, glucose tolerance, and ultrasounds.\n'
            '• **Preventative health:** Timely vaccines (whooping cough, flu), iron/folic acid guidance, and mental wellness support.\n'
            '• **Birth & infant preparation:** Creating birth preferences, planning for labor, and discussing newborn feeding.\n\n'
            'Regular antenatal visits significantly lower health risks for both mother and baby. Attend all scheduled visits even if you feel completely healthy!',
        followUps: [
          'What should I discuss at my next prenatal appointment?',
          'What blood tests are done during pregnancy?',
          'How often are antenatal visits scheduled?',
        ],
      );
    }

    // 7. Welcome Prompt 4: Prepare for prenatal visit
    if (input.contains('prepare for my visit') ||
        input.contains('prenatal appointment') ||
        input.contains('discuss at my next') ||
        input.contains('visit checklist') ||
        input.contains('ask my midwife') ||
        input.contains('ask my doctor')) {
      return const AiAssistantReply(
        text:
            'Here is a practical checklist to prepare for your next prenatal visit:\n\n'
            '📝 **1. Track Your Symptoms & Changes**\n'
            'Note any new changes in headaches, swelling, digestion, sleep, mood, or vaginal discharge.\n\n'
            '👶 **2. Baby Movements**\n'
            'If you are past 20–24 weeks, note your baby\'s typical active times and kick frequency.\n\n'
            '💊 **3. Supplements & Medications**\n'
            'Bring a list of your prenatal vitamins and any other medications to confirm their safety.\n\n'
            '❓ **4. Key Questions to Ask**\n'
            '• "Are my blood pressure and baby’s growth tracking well?"\n'
            '• "Which upcoming tests or scans should I schedule?"\n'
            '• "Which comfort measures do you recommend for my current symptoms?"\n'
            '• "What is the direct number for your on-call triage line if I have questions after hours?"',
        followUps: [
          'What is antenatal care?',
          'What are normal pregnancy symptoms?',
          'What happens during week 12 of pregnancy?',
        ],
      );
    }

    // 8. Baby movements & Kick counts
    if (input.contains('kick') ||
        input.contains('movement') ||
        input.contains('flutters') ||
        input.contains('quickening')) {
      return const AiAssistantReply(
        text:
            '**Baby Movements & Kick Counting:**\n\n'
            '• **When felt:** First-time mothers usually feel first flutters ("quickening") between weeks 18 and 22. If you have an anterior placenta, it may be closer to week 22–24.\n'
            '• **Movement progression:** Starts as gentle flutters, progressing to distinct jabs, rolls, and hiccups by week 24–28.\n'
            '• **Counting kicks (from week 28):** Choose a time when your baby is usually active (often after a meal or in the evening). Count kicks, rolls, or swishes. You should generally feel 10 distinct movements within 2 hours.\n\n'
            '🚨 **Important:** Babies do NOT run out of room or move less at the end of pregnancy. If you ever notice decreased, weak, or absent movement, contact your maternity unit immediately. Do not wait until the next day.',
        followUps: [
          'How do I do a kick count?',
          'What should I discuss at my next appointment?',
          'How does a baby develop during pregnancy?',
        ],
      );
    }

    // 9. Nausea & Morning sickness
    if (input.contains('nausea') ||
        input.contains('morning sickness') ||
        input.contains('vomit') ||
        input.contains('throwing up')) {
      return const AiAssistantReply(
        text:
            '**Managing Pregnancy Nausea ("Morning Sickness"):**\n\n'
            'Nausea affects up to 80% of pregnant women, primarily driven by rising hCG and progesterone levels. It usually peaks between weeks 8–10 and eases by weeks 14–16.\n\n'
            '💡 **Comfort Tips:**\n'
            '• **Eat small, frequent meals:** Keep crackers or dry toast by your bedside to eat before getting out of bed.\n'
            '• **Stay hydrated:** Sip cold water, clear broths, or ginger/lemon tea in small amounts between meals rather than large drinks with meals.\n'
            '• **Ginger & Vitamin B6:** Ginger tea, ginger biscuits, or vitamin B6 supplements (under clinician advice) have proven efficacy.\n'
            '• **Avoid triggers:** Strong cooking smells, spicy/greasy foods, and an empty stomach.\n\n'
            '⚠️ **When to call your doctor:** If you cannot keep fluids down for 24 hours, feel dizzy, or lose weight, you may need support for hyperemesis gravidarum.',
        followUps: [
          'What foods are easiest to digest during nausea?',
          'When does morning sickness typically end?',
          'What should I discuss with my midwife about nausea?',
        ],
      );
    }

    // 10. Nutrition, Food safety & Vitamins
    if (input.contains('nutrition') ||
        input.contains('food') ||
        input.contains('eat') ||
        input.contains('diet') ||
        input.contains('vitamin') ||
        input.contains('folic') ||
        input.contains('iron')) {
      return const AiAssistantReply(
        text:
            '**Pregnancy Nutrition & Food Safety Essentials:**\n\n'
            '🥗 **Key Nutrients:**\n'
            '• **Folic Acid (Folate):** 400–600 mcg daily to support neural tube development.\n'
            '• **Iron:** Supports the 50% increase in maternal blood volume. Found in lean meats, lentils, spinach, and fortified cereals. Pair with Vitamin C for absorption.\n'
            '• **Calcium & Vitamin D:** Vital for baby’s bones and teeth. Aim for dairy, fortified plant milks, and leafy greens.\n'
            '• **Hydration:** Aim for 8–10 cups of water daily.\n\n'
            '🚫 **Foods to Avoid or Limit:**\n'
            '• Unpasteurized milk, cheeses (brie, camembert, blue), and unpasteurized juices (Listeria risk).\n'
            '• Raw or undercooked meat, poultry, eggs, and raw shellfish/sushi.\n'
            '• High-mercury fish (shark, swordfish, king mackerel).\n'
            '• Keep caffeine under 200 mg/day (roughly one 12 oz mug of brewed coffee).',
        followUps: [
          'What snacks are good for pregnancy energy?',
          'Which fish are safe to eat during pregnancy?',
          'How much water should I drink during pregnancy?',
        ],
      );
    }

    // 11. Labor, Birth prep & Hospital bag
    if (input.contains('hospital bag') ||
        input.contains('pack') ||
        input.contains('labor') ||
        input.contains('birth plan') ||
        input.contains('contractions')) {
      return const AiAssistantReply(
        text:
            '**Labor Preparation & Hospital Bag Checklist:**\n\n'
            '🎒 **For the Mother:**\n'
            '• ID, insurance cards, and antenatal care records/booklet.\n'
            '• Comfortable loose clothing, front-opening nightgowns for feeding, and warm socks/slippers.\n'
            '• Maternity sanitary pads (2 packs) and comfortable high-waist underwear.\n'
            '• Lip balm, hair ties, toiletries, and long phone charger cable.\n\n'
            '👶 **For the Baby:**\n'
            '• 3–4 bodysuits/sleepsuits and newborn scratch mittens/hat.\n'
            '• Newborn nappies/diapers and gentle baby wipes.\n'
            '• Soft blanket and an approved infant car seat fitted in your vehicle for the ride home.\n\n'
            '⏱️ **Timing Contractions (The 5-1-1 Rule):**\n'
            'Call your hospital or birthing unit when contractions are **5 minutes apart**, lasting **1 minute each**, for at least **1 hour** (or earlier if your clinician advised).',
        followUps: [
          'How do I tell Braxton Hicks from true labor contractions?',
          'What happens during the third trimester?',
          'What should I pack for my partner in the hospital bag?',
        ],
      );
    }

    // 12. Trimester breakdown
    if (input.contains('first trimester') || input.contains('1st trimester')) {
      return const AiAssistantReply(
        text:
            '**The First Trimester (Weeks 1–13):**\n\n'
            '• **For baby:** Rapid organogenesis. The heart beats, neural tube closes, limbs bud, and fingers/toes separate. By week 12, baby is about the size of a lime and all major organs exist.\n'
            '• **For you:** Surging hormones (hCG and progesterone) can cause fatigue, tender breasts, frequent urination, and morning sickness.\n'
            '• **Care focus:** Take daily folic acid, book your initial antenatal booking visit, and arrange your 11–13 week ultrasound screening.',
        followUps: [
          'What happens during week 12 of pregnancy?',
          'How to cope with first-trimester fatigue?',
          'What is antenatal care?',
        ],
      );
    }

    if (input.contains('second trimester') || input.contains('2nd trimester')) {
      return const AiAssistantReply(
        text:
            '**The Second Trimester (Weeks 14–27):**\n\n'
            '• **For baby:** Rapid skeletal and sensory development. The fetus can hear sounds, yawn, suck thumb, and practice swallowing. Fine lanugo hair and vernix protect the skin.\n'
            '• **For you:** Early morning sickness often eases and energy levels frequently stabilize. Most mothers feel first flutter movements ("quickening") between weeks 18 and 22.\n'
            '• **Care focus:** Mid-pregnancy anatomy scan (usually between weeks 18 and 21) and gestational diabetes screening (weeks 24–28).',
        followUps: [
          'What happens at the 20-week anatomy ultrasound?',
          'When can I feel my baby kick?',
          'What is antenatal care?',
        ],
      );
    }

    if (input.contains('third trimester') || input.contains('3rd trimester')) {
      return const AiAssistantReply(
        text:
            '**The Third Trimester (Weeks 28–40):**\n\n'
            '• **For baby:** Rapid weight gain (~200g/week), lung maturation, and bone mineralization. Eyes open and close, and sleep rhythms develop.\n'
            '• **For you:** You may experience shortness of breath, heartburn, back strain, and Braxton Hicks contractions as the uterus expands.\n'
            '• **Care focus:** Appointments increase to every 2 weeks, then weekly from week 36. Track daily fetal movements, pack your hospital essentials, and review birth preferences.',
        followUps: [
          'What should I pack in my hospital bag?',
          'How do I know if contractions are real?',
          'How to do a daily kick count?',
        ],
      );
    }

    // 13. Dynamic contextual fallback incorporating user pregnancy stage
    final stageContext = pregnancyContext != null && pregnancyContext.isNotEmpty
        ? 'Based on your shared timing ($pregnancyContext), here are key topics you can explore:\n\n'
        : 'Here are key topics you can explore:\n\n';

    return AiAssistantReply(
      text:
          '$stageContext'
          '• **Weekly milestones:** What happens at week 12 or week 24?\n'
          '• **Fetal development:** Sensory, lung, and reflex development.\n'
          '• **Antenatal visits:** Routine screenings, tests, and questions for your midwife.\n'
          '• **Comfort & nutrition:** Safe foods, nausea relief, and sleep comfort.\n'
          '• **Labor preparation:** Contraction timing, hospital bag checklist, and warning signs.',
      followUps: const [
        'What happens during week 12 of pregnancy?',
        'How does a baby develop during pregnancy?',
        'What is antenatal care?',
      ],
    );
  }

  static bool _isClinicalDecisionRequest(String input) {
    return input.contains('diagnose') ||
        input.contains('do i have') ||
        input.contains('what disease') ||
        input.contains('prescribe') ||
        input.contains('what dosage') ||
        input.contains('should i take medication') ||
        input.contains('interpret my blood test') ||
        input.contains('interpret my ultrasound');
  }

  static AiAssistantReply _buildWeekMilestoneReply(int week) {
    final milestone = milestoneForWeek(week);
    final buffer = StringBuffer();
    buffer.writeln('**Week $week of Pregnancy:**\n');
    buffer.writeln(
      '${milestone.emoji} **Size:** About the size of a ${milestone.sizeComparison} (approx. ${milestone.lengthCm}, ${milestone.weightG}).\n',
    );
    buffer.writeln('**Key Developments This Week:**');
    for (final highlight in milestone.highlights) {
      buffer.writeln('• $highlight');
    }

    if (week <= 13) {
      buffer.writeln('\n*You are in the First Trimester.*');
    } else if (week <= 27) {
      buffer.writeln('\n*You are in the Second Trimester.*');
    } else {
      buffer.writeln('\n*You are in the Third Trimester.*');
    }

    final nextWeek = (week + 1).clamp(4, 40);
    return AiAssistantReply(
      text: buffer.toString(),
      followUps: [
        'What happens during week $nextWeek?',
        'What should I discuss at my next prenatal appointment?',
        'Common symptoms at this stage',
      ],
    );
  }
}
