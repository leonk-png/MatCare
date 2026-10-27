import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/ai_assistant_service.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/pregnancy_timeline.dart';

/// MatCare's chat interface. Replies are explicitly local demo content until
/// an authenticated backend implementation replaces [DemoAiAssistantService].
class AiCareScreen extends StatefulWidget {
  const AiCareScreen({super.key});

  @override
  State<AiCareScreen> createState() => _AiCareScreenState();
}

class _AiCareScreenState extends State<AiCareScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final AiAssistantService _service = const DemoAiAssistantService();
  final List<_ChatMessage> _messages = [];
  bool _sending = false;
  String? _error;
  String? _lastMessage;
  String? _pregnancyContext;
  List<String> _followUps = [];

  @override
  void initState() {
    super.initState();
    _loadContext();
  }

  Future<void> _loadContext() async {
    final profile = await OnboardingStorage.loadProfileDraft();
    final timeline = pregnancyTimelineFor(profile);
    if (!mounted || timeline == null) return;
    setState(() => _pregnancyContext = 'week ${timeline.week}, day ${timeline.day}');
  }

  Future<void> _send([String? value]) async {
    final message = (value ?? _controller.text).trim();
    if (message.isEmpty || _sending) return;
    setState(() {
      _messages.add(_ChatMessage.user(message));
      _controller.clear();
      _sending = true;
      _error = null;
      _lastMessage = message;
      _followUps = [];
    });
    _scrollToEnd();
    unawaited(_capturePostHogEvent('ai_assistant_message_sent'));
    try {
      final reply = await _service.reply(
        message: message,
        pregnancyContext: _pregnancyContext,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage.assistant(reply.text, urgent: reply.needsUrgentCare));
        _followUps = reply.followUps;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'MatCare AI could not respond. Please try again.');
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  Future<void> _capturePostHogEvent(String event) async {
    try {
      await const MethodChannel(
        'com.example.flutter_application_1/posthog_identity',
      ).invokeMethod<void>('capture', {'event': event});
    } on MissingPluginException {
      // PostHog's native client is currently configured for Android only.
    } on PlatformException {
      // Analytics must not interrupt a message request.
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _newChat() => setState(() {
    _messages.clear();
    _followUps = [];
    _error = null;
    _lastMessage = null;
  });

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MatCareTheme.background,
      body: Container(
        decoration: BoxDecoration(gradient: MatCareTheme.subtleBackgroundGradient),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(children: [
                _header(),
                Divider(height: 1, color: MatCareTheme.border),
                Expanded(child: _messages.isEmpty ? _welcome() : _conversation()),
                _composer(),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
    child: Row(children: [
      Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(color: MatCareTheme.primaryPink.withValues(alpha: .16), borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.auto_awesome_rounded, color: MatCareTheme.primaryPink),
      ),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('MatCare AI', style: MatCareTheme.headlineWhite(fontSize: 22)),
        Text('Your maternal health companion', style: MatCareTheme.captionText),
      ])),
      Semantics(
        label: 'Local demo mode. A live AI service is not connected.',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(color: MatCareTheme.inputSurface, borderRadius: BorderRadius.circular(10), border: Border.all(color: MatCareTheme.border)),
          child: const Text('Demo', style: TextStyle(color: MatCareTheme.blushPink, fontWeight: FontWeight.w700, fontSize: 11)),
        ),
      ),
      IconButton(tooltip: 'Start a new chat', onPressed: _messages.isEmpty ? null : _newChat, icon: Icon(Icons.edit_note_rounded, color: MatCareTheme.secondaryText)),
    ]),
  );

  Widget _welcome() => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 10),
      Text('How can I support you today?', style: MatCareTheme.headlineWhite(fontSize: 29)),
      const SizedBox(height: 8),
      Text('Ask questions about your pregnancy, prepare for your next appointment, or explore trusted maternal health information.', style: MatCareTheme.bodyText),
      const SizedBox(height: 22),
      ..._welcomePrompts.map((item) => _suggestionCard(item)),
      const SizedBox(height: 20),
      _safetyNotice(),
    ]),
  );

  Widget _suggestionCard(_Prompt prompt) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(color: MatCareTheme.inputSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: MatCareTheme.border)),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: _sending ? null : () => _send(prompt.message),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: MatCareTheme.primaryPink.withValues(alpha: .14), shape: BoxShape.circle), child: Icon(prompt.icon, color: MatCareTheme.blushPink)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(prompt.title, style: MatCareTheme.chipLabel), const SizedBox(height: 3), Text(prompt.description, style: MatCareTheme.captionText)])),
          Icon(Icons.arrow_forward_rounded, color: MatCareTheme.secondaryText, size: 18),
        ]),
      ),
    ),
  );

  Widget _conversation() => ListView(
    controller: _scrollController,
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
    children: [
      ..._messages.map(_messageBubble),
      if (_sending) const _TypingIndicator(),
      if (_error != null) _errorCard(),
      if (_followUps.isNotEmpty && !_sending) _followUpChips(),
      const SizedBox(height: 8),
      _safetyNotice(compact: true),
    ],
  );

  Widget _messageBubble(_ChatMessage message) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Semantics(
        label: isUser ? 'Your message' : message.urgent ? 'Urgent care notice' : 'MatCare AI demo response',
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isUser ? MatCareTheme.primaryPink : message.urgent ? MatCareTheme.emergency.withValues(alpha: .16) : MatCareTheme.inputSurface,
            borderRadius: BorderRadius.only(topLeft: const Radius.circular(16), topRight: const Radius.circular(16), bottomLeft: Radius.circular(isUser ? 16 : 4), bottomRight: Radius.circular(isUser ? 4 : 16)),
            border: isUser ? null : Border.all(color: message.urgent ? MatCareTheme.emergency : MatCareTheme.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!isUser) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(message.urgent ? 'URGENT SUPPORT' : 'MATCARE AI • DEMO', style: TextStyle(color: message.urgent ? MatCareTheme.emergency : MatCareTheme.blushPink, fontWeight: FontWeight.w700, letterSpacing: .6, fontSize: 10))),
            Text(message.text, style: const TextStyle(color: MatCareTheme.white, height: 1.45, fontSize: 14)),
          ]),
        ),
      ),
    );
  }

  Widget _errorCard() => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: MatCareTheme.emergency.withValues(alpha: .12), borderRadius: BorderRadius.circular(12), border: Border.all(color: MatCareTheme.emergency)),
    child: Row(children: [const Icon(Icons.error_outline_rounded, color: MatCareTheme.emergency), const SizedBox(width: 8), Expanded(child: Text(_error!, style: MatCareTheme.captionText)), TextButton(onPressed: _lastMessage == null ? null : () => _send(_lastMessage), child: const Text('Retry'))]),
  );

  Widget _followUpChips() => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Wrap(spacing: 8, runSpacing: 8, children: _followUps.map((text) => ActionChip(label: Text(text), onPressed: () => _send(text), backgroundColor: MatCareTheme.inputSurface, side: BorderSide(color: MatCareTheme.border), labelStyle: const TextStyle(color: MatCareTheme.blushPink, fontSize: 12))).toList()),
  );

  Widget _composer() => Container(
    padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + MediaQuery.of(context).viewInsets.bottom),
    decoration: BoxDecoration(color: MatCareTheme.background, border: Border(top: BorderSide(color: MatCareTheme.border))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(child: TextField(
        controller: _controller,
        enabled: !_sending,
        minLines: 1,
        maxLines: 4,
        textCapitalization: TextCapitalization.sentences,
        style: MatCareTheme.inputText,
        decoration: MatCareTheme.inputDecoration(hint: 'Ask MatCare anything about maternal health…', suffix: _controller.text.isEmpty ? null : IconButton(tooltip: 'Clear message', onPressed: _sending ? null : _controller.clear, icon: Icon(Icons.close_rounded, color: MatCareTheme.secondaryText))),
        onChanged: (_) => setState(() {}),
      )),
      const SizedBox(width: 8),
      Semantics(label: 'Send message', button: true, child: IconButton.filled(onPressed: _sending ? null : () => _send(), icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: MatCareTheme.white)) : const Icon(Icons.send_rounded), style: IconButton.styleFrom(backgroundColor: MatCareTheme.primaryPink, foregroundColor: MatCareTheme.white))),
    ]),
  );

  Widget _safetyNotice({bool compact = false}) => Container(
    padding: EdgeInsets.all(compact ? 11 : 14),
    decoration: BoxDecoration(color: MatCareTheme.primaryPink.withValues(alpha: .10), borderRadius: BorderRadius.circular(14)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.info_outline_rounded, color: MatCareTheme.blushPink, size: 19), const SizedBox(width: 9), Expanded(child: Text('MatCare AI provides health education and general guidance. It does not replace professional medical care. For urgent or concerning symptoms, contact a qualified healthcare professional or local emergency service.', style: MatCareTheme.captionText))]),
  );
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'MatCare AI is responding',
    child: Align(alignment: Alignment.centerLeft, child: Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: MatCareTheme.inputSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: MatCareTheme.border)), child: const SizedBox(width: 24, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: MatCareTheme.blushPink))),
  ));
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final bool urgent;
  const _ChatMessage.user(this.text) : isUser = true, urgent = false;
  const _ChatMessage.assistant(this.text, {this.urgent = false}) : isUser = false;
}

class _Prompt {
  final IconData icon;
  final String title, description, message;
  const _Prompt(this.icon, this.title, this.description, this.message);
}

const _welcomePrompts = [
  _Prompt(Icons.favorite_outline_rounded, 'My Pregnancy', 'What should I know about my pregnancy stage?', 'What should I know about my pregnancy stage?'),
  _Prompt(Icons.spa_outlined, 'Nutrition & Wellness', 'How can I maintain healthy habits during pregnancy?', 'How can I maintain healthy habits during pregnancy?'),
  _Prompt(Icons.health_and_safety_outlined, 'Symptoms & Health', 'Help me understand a symptom and when to seek care.', 'Help me understand a symptom and when to seek care.'),
  _Prompt(Icons.event_note_rounded, 'Prepare for My Visit', 'What questions should I ask at my next antenatal appointment?', 'What questions should I ask at my next antenatal appointment?'),
];
