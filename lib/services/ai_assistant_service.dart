import 'clerk_auth_service.dart';
import 'worker_api_client.dart';

/// Boundary for the local demo and authenticated server-side AI implementation.
/// The demo never sends messages anywhere; the Worker implementation sends
/// bounded chat text only after the screen obtains the user's disclosure consent.
abstract class AiAssistantService {
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  });

  bool get sendsToExternalProvider => false;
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

class DemoAiAssistantService implements AiAssistantService {
  const DemoAiAssistantService();

  @override
  bool get sendsToExternalProvider => false;

  static const _urgentTerms = [
    'bleeding',
    'severe pain',
    'chest pain',
    'trouble breathing',
    'faint',
    'seizure',
    'reduced movement',
    'not moving',
  ];

  @override
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final input = message.toLowerCase();
    if (_urgentTerms.any(input.contains)) {
      return const AiAssistantReply(
        needsUrgentCare: true,
        text: 'I cannot assess urgent symptoms safely. Please contact a qualified healthcare professional or your local emergency service now. If you can, ask someone you trust to help you seek care.',
      );
    }
    if (input.contains('visit') ||
        input.contains('appointment') ||
        input.contains('midwife')) {
      return const AiAssistantReply(
        text: 'For your next antenatal visit, you could write down changes you have noticed, questions about your care plan, and any practical support you need. Your care team can tell you what is relevant for you.',
        followUps: [
          'What should I ask my midwife?',
          'Help me make a visit checklist',
        ],
      );
    }
    if (input.contains('nutrition') ||
        input.contains('wellness') ||
        input.contains('healthy habit')) {
      return const AiAssistantReply(
        text: 'Healthy habits in pregnancy are individual. A qualified clinician or nutrition professional can help you choose food, movement, rest, and supplement plans that fit your needs. I can help you prepare questions for that conversation.',
        followUps: [
          'Help me prepare nutrition questions',
          'How can I track questions for my care team?',
        ],
      );
    }
    final context = pregnancyContext == null
        ? ' I do not have your pregnancy timing, so I will avoid assumptions about your stage.'
        : ' I can see the timing you chose to share: $pregnancyContext.';
    return AiAssistantReply(
      text:
          'This is a local demo response, not advice from a live AI or clinician.$context MatCare can provide general education and help you organise questions, but a healthcare professional is best placed to advise you personally.',
      followUps: const [
        'Can you explain that more simply?',
        'What should I ask my care team?',
      ],
    );
  }
}

class WorkerAiAssistantService implements AiAssistantService {
  WorkerAiAssistantService({required this.client});
  final WorkerApiClient client;

  @override
  bool get sendsToExternalProvider => true;

  @override
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  }) async {
    final data = await client.post<Map<String, dynamic>>(
      '/api/ai/chat',
      {
        'message': message,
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
    return AiAssistantReply(
      text: data['reply'] as String,
      needsUrgentCare: data['urgent'] == true,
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

  factory WorkerAiAssistantService.fromAppConfig() => WorkerAiAssistantService(
    client: WorkerApiClient(accessToken: ClerkAuthService().accessToken),
  );
}
