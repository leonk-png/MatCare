import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../models/maternal_profile.dart';

import '../services/ai_assistant_service.dart';
import '../services/onboarding_storage.dart';
import '../theme/app_theme.dart';
import '../utils/pregnancy_timeline.dart';
import '../services/worker_api_client.dart';
import '../services/secure_local_preferences.dart';
import '../models/fundal_height_reading.dart';

/// MatCare's educational chat interface. Uses Gemini when the authenticated
/// Worker is configured; otherwise the screen clearly labels the local demo.
class AiCareScreen extends StatefulWidget {
  const AiCareScreen({super.key, this.service, this.initialPrompt});
  final AiAssistantService? service;
  final String? initialPrompt;

  @override
  State<AiCareScreen> createState() => _AiCareScreenState();
}

class _AiCareScreenState extends State<AiCareScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late AiAssistantService _service;
  final List<_ChatMessage> _messages = [];
  bool _sending = false;
  String? _error;
  String? _lastMessage;
  String? _pregnancyContext;
  List<String> _followUps = [];
  bool _externalAiConsentGiven = false;
  bool _shareProfileContext = false;
  String? _editablePregnancyContext;
  static const _savedChatsKey = 'matcare_ai_saved_chats';

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? AiAssistantService.createBestService();
    if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      _controller.text = widget.initialPrompt!;
    }
    _loadContext();
  }

  Future<void> _loadContext() async {
    final profile = await OnboardingStorage.loadProfileDraft();
    final timeline = pregnancyTimelineFor(profile);
    final week = timeline?.week ?? profile.pregnancyWeekNumber ?? 20;
    final trimester =
        timeline?.trimester ??
        (week <= 13
            ? 'First trimester'
            : week <= 27
            ? 'Second trimester'
            : 'Third trimester');
    final bloodType = profile.bloodType?.display ?? 'Not specified';
    final allergies =
        (profile.allergiesText != null &&
            profile.allergiesText!.trim().isNotEmpty)
        ? profile.allergiesText!.trim()
        : 'None known';
    final conditions = profile.conditions.isNotEmpty
        ? profile.conditions.map((c) => c.display).join(', ')
        : 'None reported';

    if (!mounted) return;
    setState(() {
      _pregnancyContext =
          'Gestational Age: Week $week ($trimester), Day ${timeline?.day ?? 0} | '
          'Blood Type: $bloodType | '
          'Known Allergies: $allergies | '
          'Medical Conditions: $conditions';
    });
  }

  Future<void> _send([String? value]) async {
    final message = (value ?? _controller.text).trim();
    if (message.isEmpty || _sending) return;
    final service = _service;
    if (service.sendsToExternalProvider && !_externalAiConsentGiven) {
      final agreed = await _confirmExternalAiUse();
      if (!agreed || !mounted) return;
      _externalAiConsentGiven = true;
    }
    // Capture history BEFORE adding the current message, so it is not duplicated.
    final history = _messages
        .map(
          (item) => AiChatTurn(
            role: item.isUser ? 'user' : 'assistant',
            text: item.text,
          ),
        )
        .toList();
    setState(() {
      _messages.add(_ChatMessage.user(message));
      _controller.clear();
      _sending = true;
      _error = null;
      _lastMessage = message;
      _followUps = [];
    });
    _scrollToEnd();
    try {
      final reply = await service.reply(
        message: message,
        pregnancyContext: _shareProfileContext
            ? _editablePregnancyContext
            : null,
        history: history,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage.assistant(reply.text, urgent: reply.needsUrgentCare),
        );
        _followUps = reply.followUps;
      });
    } catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  Future<bool> _confirmExternalAiUse() async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: MatCareTheme.secondarySurfaceColor(context),
          title: const Text('Use Gemini for this chat?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'When enabled, questions are processed by Google Gemini to provide conversational pregnancy education.',
                  style: TextStyle(fontSize: 14, height: 1.4),
                ),
                SizedBox(height: 8),
                Text(
                  'Profile details are excluded unless you enable them with the context control.',
                ),
                SizedBox(height: 8),
                Text(
                  'Google’s data handling depends on the API project’s plan. On the free tier, submitted prompts and responses may be used to improve Google products. Avoid names and sensitive medical details.',
                ),
                SizedBox(height: 12),
                Text(
                  '• Chat history is not retained on MatCare servers.\n'
                  '• Avoid sharing names, contact details, or private medical records.\n'
                  '• Educational guidance only — does not replace clinical maternity care.',
                  style: TextStyle(fontSize: 13, height: 1.45),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _retry() async {
    if (_sending || _lastMessage == null) return;
    final service = _service;
    final history = _messages.length > 1
        ? _messages
              .take(_messages.length - 1)
              .map(
                (item) => AiChatTurn(
                  role: item.isUser ? 'user' : 'assistant',
                  text: item.text,
                ),
              )
              .toList()
        : <AiChatTurn>[];
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final reply = await service.reply(
        message: _lastMessage!,
        pregnancyContext: _shareProfileContext
            ? _editablePregnancyContext
            : null,
        history: history,
      );
      if (mounted) {
        setState(() {
          _messages.add(
            _ChatMessage.assistant(reply.text, urgent: reply.needsUrgentCare),
          );
          _followUps = reply.followUps;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = _friendlyError(error));
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  String _friendlyError(Object error) {
    if (error is WorkerApiException) {
      if (error.code == 'API_URL_NOT_CONFIGURED') {
        return 'MatCare API URL is not configured. Switch to Demo mode or set MATCARE_API_BASE_URL.';
      }
      return error.message;
    }
    return 'MatCare AI could not respond. Check your connection or try again.';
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

  Future<void> _editContext() async {
    final controller = TextEditingController(
      text: _editablePregnancyContext ?? _pregnancyContext ?? '',
    );
    var share = _shareProfileContext;
    final result = await showDialog<(bool, String)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: const Text('AI profile context'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Profile details are not sent by default. Turn this on to include the text below with AI questions.',
                ),
                SwitchListTile(
                  value: share,
                  title: const Text('Share with AI'),
                  onChanged: (v) => update(() => share = v),
                ),
                TextField(
                  controller: controller,
                  enabled: share,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Context to share',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, (share, controller.text.trim())),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      setState(() {
        _shareProfileContext = result.$1;
        _editablePregnancyContext = result.$2;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _readSavedChats(
    SecureLocalPreferences prefs,
  ) async {
    final raw = await prefs.getString(_savedChatsKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveChat() async {
    if (_messages.isEmpty) return;
    final prefs = await SecureLocalPreferences.getInstance();
    final chats = await _readSavedChats(prefs);
    chats.insert(0, {
      'savedAt': DateTime.now().toIso8601String(),
      'messages': _messages
          .map((m) => {'text': m.text, 'user': m.isUser, 'urgent': m.urgent})
          .toList(),
    });
    await prefs.setString(_savedChatsKey, jsonEncode(chats.take(20).toList()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chat saved on this device')),
      );
    }
  }

  Future<void> _openSavedChats() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final chats = await _readSavedChats(prefs);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Saved chats'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SizedBox(
            width: double.maxFinite,
            child: chats.isEmpty
              ? const Text('No chats saved on this device.')
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (var i = 0; i < chats.length; i++)
                      ListTile(
                        title: Text('Chat ${chats.length - i}'),
                        subtitle: Text(chats[i]['savedAt']?.toString() ?? ''),
                        onTap: () {
                          final items = (chats[i]['messages'] as List)
                              .cast<Map>();
                          setState(() {
                            _messages
                              ..clear()
                              ..addAll(
                                items.map(
                                  (m) => _ChatMessage(
                                    m['text'].toString(),
                                    m['user'] == true,
                                    m['urgent'] == true,
                                  ),
                                ),
                              );
                          });
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await prefs.remove(_savedChatsKey);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Delete all'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAsClinicianQuestion(String answer) async {
    final suggested =
        RegExp(r'[^.!?]*\?').firstMatch(answer)?.group(0)?.trim() ?? '';
    final questionController = TextEditingController(text: suggested);
    final question = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Question for your care team'),
        content: TextField(
          controller: questionController,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Write a question to discuss at your next visit',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, questionController.text.trim()),
            child: const Text('Save question'),
          ),
        ],
      ),
    );
    questionController.dispose();
    if (question == null || question.isEmpty) return;
    final questions = await ClinicVisitDataStorage.getDoctorQuestions();
    if (!questions.contains(question)) {
      await ClinicVisitDataStorage.saveDoctorQuestions([
        question,
        ...questions,
      ]);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to clinician visit questions')),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      body: Container(
        decoration: BoxDecoration(
          color: MatCareTheme.isLight(context)
              ? MatCareTheme.pageColor(context)
              : null,
          gradient: MatCareTheme.isLight(context)
              ? null
              : MatCareTheme.subtleBackgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  _header(),
                  Divider(height: 1, color: MatCareTheme.borderColor(context)),
                  Expanded(
                    child: _messages.isEmpty ? _welcome() : _conversation(),
                  ),
                  _composer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
    child: Row(
      children: [
        if (Navigator.of(context).canPop()) ...[
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: MatCareTheme.textColor(context),
            ),
          ),
          const SizedBox(width: 4),
        ],
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: MatCareTheme.primaryPink.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: MatCareTheme.primaryPink,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MatCare AI',
                style: MatCareTheme.headlineWhite(fontSize: 22)
                    .copyWith(color: MatCareTheme.textColor(context)),
              ),
              Text(
                'Pregnancy education assistant',
                style: MatCareTheme.captionText.copyWith(
                  color: MatCareTheme.mutedColor(context),
                ),
              ),
            ],
          ),
        ),
        Semantics(
          label: _service.sendsToExternalProvider
              ? 'Gemini API configured; tap to switch to local demo mode.'
              : 'Local demo mode. Tap to switch to Gemini mode.',
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              setState(() {
                if (_service.sendsToExternalProvider) {
                  _service = const DemoAiAssistantService();
                } else {
                  _service =
                      AiAssistantService.createLiveService() ??
                      const DemoAiAssistantService();
                }
                _error = null;
              });
              final isGemini = _service.sendsToExternalProvider;
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isGemini
                        ? 'Switched to Gemini Live AI mode'
                        : 'Switched to Offline Knowledge mode',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: MatCareTheme.secondarySurfaceColor(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: MatCareTheme.borderColor(context)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _service.sendsToExternalProvider
                        ? Icons.auto_awesome_rounded
                        : Icons.menu_book_rounded,
                    size: 13,
                    color: MatCareTheme.accentTextColor(context),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _service.sendsToExternalProvider ? 'Gemini' : 'Demo',
                    style: TextStyle(
                      color: MatCareTheme.accentTextColor(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: 'AI chat options',
          onSelected: (action) {
            switch (action) {
              case 'context':
                _editContext();
                break;
              case 'saved':
                _openSavedChats();
                break;
              case 'save':
                _saveChat();
                break;
              case 'clear':
                _newChat();
                break;
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'context',
              child: Text('AI profile context'),
            ),
            const PopupMenuItem(value: 'saved', child: Text('Saved chats')),
            PopupMenuItem(
              value: 'save',
              enabled: _messages.isNotEmpty && !_sending,
              child: const Text('Save chat on this device'),
            ),
            PopupMenuItem(
              value: 'clear',
              enabled: _messages.isNotEmpty && !_sending,
              child: const Text('Clear conversation'),
            ),
          ],
          icon: Icon(
            Icons.more_vert_rounded,
            color: MatCareTheme.mutedColor(context),
          ),
        ),
      ],
    ),
  );

  Widget _welcome() => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text(
          'Maternal Health Education',
          style: MatCareTheme.headlineWhite(fontSize: 26)
              .copyWith(color: MatCareTheme.textColor(context)),
        ),
        const SizedBox(height: 8),
        Text(
          'Evidence-based information about baby milestones, symptom relief, visit preparation, and birth planning.',
          style: MatCareTheme.bodyText.copyWith(
            color: MatCareTheme.mutedColor(context),
          ),
        ),
        const SizedBox(height: 22),
        ..._welcomePrompts.map((item) => _suggestionCard(item)),
        const SizedBox(height: 20),
        _safetyNotice(),
      ],
    ),
  );

  Widget _suggestionCard(_Prompt prompt) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: MatCareTheme.secondarySurfaceColor(context),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: MatCareTheme.borderColor(context)),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: _sending ? null : () => _send(prompt.message),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: MatCareTheme.accentTextColor(context)
                    .withValues(alpha: .14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                prompt.icon,
                color: MatCareTheme.accentTextColor(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prompt.title,
                    style: MatCareTheme.chipLabel.copyWith(
                      color: MatCareTheme.textColor(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    prompt.description,
                    style: MatCareTheme.captionText.copyWith(
                      color: MatCareTheme.mutedColor(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_rounded,
              color: MatCareTheme.mutedColor(context),
              size: 18,
            ),
          ],
        ),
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
        label: isUser
            ? 'Your message'
            : message.urgent
            ? 'Urgent care notice'
            : 'MatCare AI educational response',
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isUser
                ? MatCareTheme.primaryPink
                : message.urgent
                ? MatCareTheme.emergency.withValues(alpha: .16)
                : MatCareTheme.secondarySurfaceColor(context),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
            border: isUser
                ? null
                : Border.all(
                    color: message.urgent
                        ? MatCareTheme.emergency
                        : MatCareTheme.borderColor(context),
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    message.urgent
                        ? 'URGENT SUPPORT'
                        : _service.sendsToExternalProvider
                        ? 'MATCARE AI • EDUCATIONAL'
                        : 'MATCARE AI • DEMO',
                    style: TextStyle(
                      color: message.urgent
                          ? MatCareTheme.emergency
                          : MatCareTheme.accentTextColor(context),
                      fontWeight: FontWeight.w700,
                      letterSpacing: .6,
                      fontSize: 10,
                    ),
                  ),
                ),
              if (isUser)
                Text(
                  message.text,
                  style: TextStyle(
                    color: MatCareTheme.white,
                    height: 1.45,
                    fontSize: 14,
                  ),
                )
              else
                MarkdownBody(
                  data: message.text,
                  styleSheet: MarkdownStyleSheet(
                    p: TextStyle(
                      color: message.urgent
                          ? MatCareTheme.textColor(context)
                          : MatCareTheme.textColor(context),
                      height: 1.45,
                      fontSize: 14,
                    ),
                    strong: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    listBullet: TextStyle(
                      color: MatCareTheme.textColor(context),
                      fontSize: 14,
                    ),
                    blockquote: TextStyle(
                      color: MatCareTheme.mutedColor(context),
                      fontSize: 14,
                    ),
                  ),
                  shrinkWrap: true,
                ),
              if (!isUser && message.urgent)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: MatCareTheme.emergency,
                                  foregroundColor: MatCareTheme.white,
                                ),
                                onPressed: () =>
                                    Navigator.of(context).pushNamed('/sos'),
                                icon: const Icon(Icons.call, size: 18),
                                label: const Text(
                                  'Open local SOS',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: MatCareTheme.emergency,
                                  side: BorderSide(
                                    color: MatCareTheme.emergency,
                                    width: 1.5,
                                  ),
                                ),
                                onPressed: () =>
                                    Navigator.of(context).pushNamed('/sos'),
                                icon: const Icon(
                                  Icons.emergency_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'SOS Screen',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Immediate clinical attention recommended. Use SOS for maintained local emergency numbers and your trusted contact.',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: MatCareTheme.emergency,
                        ),
                      ),
                    ],
                  ),
                ),
              if (!isUser)
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    icon: const Icon(Icons.help_outline_rounded, size: 16),
                    color: MatCareTheme.mutedColor(context),
                    tooltip: 'Save as a clinician visit question',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _saveAsClinicianQuestion(message.text),
                  ),
                ),
              if (!isUser)
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    color: MatCareTheme.mutedColor(context),
                    tooltip: 'Copy message',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: message.text));
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Copied to clipboard'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorCard() => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: MatCareTheme.emergency.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: MatCareTheme.emergency),
    ),
    child: Row(
      children: [
        Icon(Icons.error_outline_rounded, color: MatCareTheme.emergency),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _error!,
            style: MatCareTheme.captionText.copyWith(
              color: MatCareTheme.mutedColor(context),
            ),
          ),
        ),
        if (_service.sendsToExternalProvider)
          TextButton(
            onPressed: () {
              setState(() {
                _service = const DemoAiAssistantService();
                _error = null;
              });
              _retry();
            },
            child: const Text('Use Demo'),
          ),
        TextButton(
          onPressed: _lastMessage == null ? null : _retry,
          child: const Text('Retry'),
        ),
      ],
    ),
  );

  Widget _followUpChips() => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _followUps
          .map(
            (text) => ActionChip(
              label: Text(text),
              onPressed: () => _send(text),
              backgroundColor: MatCareTheme.secondarySurfaceColor(context),
              side: BorderSide(color: MatCareTheme.borderColor(context)),
              labelStyle: TextStyle(
                color: MatCareTheme.accentTextColor(context),
                fontSize: 12,
              ),
            ),
          )
          .toList(),
    ),
  );

  Widget _composer() => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
    decoration: BoxDecoration(
      color: MatCareTheme.pageColor(context),
      border: Border(top: BorderSide(color: MatCareTheme.borderColor(context))),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            enabled: !_sending,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: MatCareTheme.inputText.copyWith(
              color: MatCareTheme.textColor(context),
            ),
            decoration: MatCareTheme.inputDecoration(
              context: context,
              hint: 'Ask a question about symptoms, milestones, or prenatal visits…',
              suffix: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear message',
                      onPressed: _sending ? null : _controller.clear,
                      icon: Icon(
                        Icons.close_rounded,
                        color: MatCareTheme.mutedColor(context),
                      ),
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          label: 'Send message',
          button: true,
          child: IconButton.filled(
            onPressed: _sending ? null : () => _send(),
            icon: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: MatCareTheme.white,
                    ),
                  )
                : const Icon(Icons.send_rounded),
            style: IconButton.styleFrom(
              backgroundColor: MatCareTheme.primaryPink,
              foregroundColor: MatCareTheme.white,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _safetyNotice({bool compact = false}) => Container(
    padding: EdgeInsets.all(compact ? 11 : 14),
    decoration: BoxDecoration(
      color: MatCareTheme.primaryPink.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.shield_outlined,
          color: MatCareTheme.accentTextColor(context),
          size: 19,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            'MatCare AI provides health education and does not replace professional medical care. For severe or urgent symptoms, contact your maternity triage line or emergency services immediately.',
            style: MatCareTheme.captionText.copyWith(
              color: MatCareTheme.mutedColor(context),
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'MatCare AI is responding',
    child: Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: MatCareTheme.secondarySurfaceColor(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: MatCareTheme.borderColor(context)),
        ),
        child: SizedBox(
          width: 24,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: MatCareTheme.primaryPink,
          ),
        ),
      ),
    ),
  );
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final bool urgent;
  const _ChatMessage(this.text, this.isUser, this.urgent);
  const _ChatMessage.user(this.text) : isUser = true, urgent = false;
  const _ChatMessage.assistant(this.text, {this.urgent = false})
    : isUser = false;
}

class _Prompt {
  final IconData icon;
  final String title, description, message;
  const _Prompt(this.icon, this.title, this.description, this.message);
}

const _welcomePrompts = [
  _Prompt(
    Icons.calendar_month_outlined,
    'Week-by-week milestones',
    'What happens during week 12 of pregnancy?',
    'What happens during week 12 of pregnancy?',
  ),
  _Prompt(
    Icons.child_care_rounded,
    'Fetal development',
    'How does a baby develop during pregnancy?',
    'How does a baby develop during pregnancy?',
  ),
  _Prompt(
    Icons.medical_services_outlined,
    'Antenatal checkups',
    'What is antenatal care?',
    'What is antenatal care?',
  ),
  _Prompt(
    Icons.checklist_rounded,
    'Clinician visit prep',
    'What should I discuss at my next prenatal appointment?',
    'What should I discuss at my next prenatal appointment?',
  ),
];
