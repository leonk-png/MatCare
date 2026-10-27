/// Boundary for a future authenticated, server-side AI integration.
///
/// The current implementation is intentionally a local demo. It does not send
/// data anywhere, diagnose conditions, or use a provider key in the client.
abstract class AiAssistantService {
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
  });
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

  static const _urgentTerms = [
    'bleeding', 'severe pain', 'chest pain', 'trouble breathing',
    'faint', 'seizure', 'reduced movement', 'not moving',
  ];

  @override
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final input = message.toLowerCase();
    if (_urgentTerms.any(input.contains)) {
      return const AiAssistantReply(
        needsUrgentCare: true,
        text: 'I cannot assess urgent symptoms safely. Please contact a qualified healthcare professional or your local emergency service now. If you can, ask someone you trust to help you seek care.',
      );
    }
    if (input.contains('visit') || input.contains('appointment') || input.contains('midwife')) {
      return const AiAssistantReply(
        text: 'For your next antenatal visit, you could write down changes you have noticed, questions about your care plan, and any practical support you need. Your care team can tell you what is relevant for you.',
        followUps: ['What should I ask my midwife?', 'Help me make a visit checklist'],
      );
    }
    if (input.contains('nutrition') || input.contains('wellness') || input.contains('healthy habit')) {
      return const AiAssistantReply(
        text: 'Healthy habits in pregnancy are individual. A qualified clinician or nutrition professional can help you choose food, movement, rest, and supplement plans that fit your needs. I can help you prepare questions for that conversation.',
        followUps: ['Help me prepare nutrition questions', 'How can I track questions for my care team?'],
      );
    }
    final context = pregnancyContext == null ? ' I do not have your pregnancy timing, so I will avoid assumptions about your stage.' : ' I can see the timing you chose to share: $pregnancyContext.';
    return AiAssistantReply(
      text: 'This is a local demo response, not advice from a live AI or clinician.$context MatCare can provide general education and help you organise questions, but a healthcare professional is best placed to advise you personally.',
      followUps: const ['Can you explain that more simply?', 'What should I ask my care team?'],
    );
  }
}
