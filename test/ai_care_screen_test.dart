import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_2/screens/ai_care_screen.dart';
import 'package:flutter_application_2/services/ai_assistant_service.dart';

class _FakeAiService implements AiAssistantService {
  _FakeAiService({
    this.external = false,
    this.failFirst = false,
    this.delay = Duration.zero,
  });
  final bool external;
  final bool failFirst;
  final Duration delay;
  int calls = 0;

  @override
  bool get sendsToExternalProvider => external;

  @override
  String get serviceName => 'Fake AI';

  @override
  Future<AiAssistantReply> reply({
    required String message,
    String? pregnancyContext,
    List<AiChatTurn> history = const [],
  }) async {
    calls++;
    if (failFirst && calls == 1) throw Exception('simulated network failure');
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return const AiAssistantReply(text: 'A general educational answer.');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets(
    'shows education disclaimer and asks before using external Gemini',
    (tester) async {
      final service = _FakeAiService(external: true);
      await tester.pumpWidget(
        MaterialApp(home: AiCareScreen(service: service)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('What happens during week 12 of pregnancy?'),
        findsOneWidget,
      );
      expect(
        find.textContaining('does not replace professional medical care'),
        findsOneWidget,
      );

      await tester.tap(find.text('What happens during week 12 of pregnancy?'));
      await tester.pumpAndSettle();
      expect(find.text('Use Gemini for this chat?'), findsOneWidget);
      expect(service.calls, 0);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(service.calls, 1);
      expect(find.text('A general educational answer.'), findsOneWidget);
    },
  );

  testWidgets('Gemini consent dialog fits a short mobile viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(home: AiCareScreen(service: _FakeAiService(external: true))),
    );
    await tester.pumpAndSettle();
    final prompt = find.text('What happens during week 12 of pregnancy?');
    await tester.ensureVisible(prompt);
    await tester.tap(prompt);
    await tester.pumpAndSettle();

    expect(find.text('Use Gemini for this chat?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'keeps demo mode local and retries a failed message without duplicating it',
    (tester) async {
      final service = _FakeAiService(failFirst: true);
      await tester.pumpWidget(
        MaterialApp(home: AiCareScreen(service: service)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('What happens during week 12 of pregnancy?'));
      await tester.pumpAndSettle();
      expect(service.calls, 1);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(service.calls, 2);
      expect(find.text('A general educational answer.'), findsOneWidget);
      expect(
        find.text('What happens during week 12 of pregnancy?'),
        findsOneWidget,
      );
    },
  );

  testWidgets('shows a typing state while waiting for a reply', (tester) async {
    final service = _FakeAiService(delay: const Duration(milliseconds: 100));
    await tester.pumpWidget(MaterialApp(home: AiCareScreen(service: service)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('What happens during week 12 of pregnancy?'));
    await tester.pump();
    expect(find.bySemanticsLabel('MatCare AI is responding'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(find.text('A general educational answer.'), findsOneWidget);
  });
}
