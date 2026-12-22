import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arivu_ai/features/assistant/models/voice_config.dart';
import 'package:arivu_ai/features/chat/service/local_ai_service.dart';
import 'package:arivu_ai/features/settings/presentation/memory_manager_screen.dart';
import 'package:arivu_ai/tools/memory_tool.dart';
import 'package:arivu_ai/tools/tool_registry.dart';

void main() {
  group('Sprint 2.1 — Personal Memory Tool Unit Tests', () {
    test('MemoryTool is registered in ToolRegistry', () {
      final names = ToolRegistry.tools.map((t) => t.name).toList();
      expect(names, contains('manage_memory'));
    });

    test('Parses save memory intents accurately', () {
      final r1 = MemoryTool.parse('Remember that I am a Flutter developer');
      expect(r1.action, MemoryAction.save);
      expect(r1.fact, 'I am a Flutter developer');

      final r2 = MemoryTool.parse("Remember my dog's name is Max.");
      expect(r2.action, MemoryAction.save);
      expect(r2.fact, "my dog's name is Max");

      final r3 = MemoryTool.parse('Save to memory: I prefer concise answers');
      expect(r3.action, MemoryAction.save);
      expect(r3.fact, 'I prefer concise answers');
    });

    test('Parses list and forget memory intents accurately', () {
      expect(
        MemoryTool.parse('What do you remember about me?').action,
        MemoryAction.list,
      );
      expect(
        MemoryTool.parse('Show my memories').action,
        MemoryAction.list,
      );

      final forgetOne = MemoryTool.parse('Forget that I am a Flutter developer');
      expect(forgetOne.action, MemoryAction.forget);
      expect(forgetOne.fact, 'I am a Flutter developer');

      expect(
        MemoryTool.parse('Clear all my memories').action,
        MemoryAction.forgetAll,
      );
    });

    test('Rejects reminders and general conversational questions', () {
      expect(
        MemoryTool.parse('Remind me to drink water in 10 minutes').isMemoryIntent,
        isFalse,
      );
      expect(
        MemoryTool.parse('Do you remember the Battle of Panipat?').isMemoryIntent,
        isFalse,
      );
      expect(
        MemoryTool.parse('What is the capital of India?').isMemoryIntent,
        isFalse,
      );
    });

    test('buildMemoryPromptBlock formats saved facts compactly', () {
      final block = MemoryTool.buildMemoryPromptBlock([
        {'id': 1, 'fact': 'I live in Bengaluru'},
        {'id': 2, 'fact': 'I prefer Dart and Flutter'},
      ]);
      expect(block, contains('USER PERSONAL MEMORY'));
      expect(block, contains('- I live in Bengaluru'));
      expect(block, contains('- I prefer Dart and Flutter'));
      expect(MemoryTool.buildMemoryPromptBlock([]), isEmpty);
    });
  });

  group('Sprint 2.1 — Multilingual VoiceConfig Unit Tests', () {
    test('AppLanguage generates instructions for non-English languages only', () {
      expect(AppLanguage.english.systemInstruction, isEmpty);
      expect(AppLanguage.kannada.systemInstruction, contains('Kannada'));
      expect(AppLanguage.kannada.systemInstruction, contains('ಕನ್ನಡ'));
      expect(AppLanguage.hindi.systemInstruction, contains('हिन्दी'));
    });

    test('VoiceConfig serializes and restores AppLanguage cleanly', () {
      const cfg = VoiceConfig(
        speechRate: 0.6,
        pitch: 1.0,
        language: AppLanguage.kannada,
      );
      final restored = VoiceConfig.fromJson(cfg.toJson());
      expect(restored.language, equals(AppLanguage.kannada));
      expect(restored.language.code, equals('kn-IN'));
    });
  });

  group('Sprint 2.1 — MemoryManagerScreen Widget Tests', () {
    testWidgets('Renders empty state and saved memory list', (tester) async {
      final aiService = LocalAiService();

      await tester.pumpWidget(
        MaterialApp(
          home: MemoryManagerScreen(
            aiService: aiService,
            initialMemories: const [],
          ),
        ),
      );

      expect(find.text('Personal Memory'), findsOneWidget);
      expect(find.text('No Saved Memories Yet'), findsOneWidget);
      expect(find.text('Use Personal Memory in Chats'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: MemoryManagerScreen(
            key: const ValueKey('populated'),
            aiService: aiService,
            initialMemories: const [
              {'id': 1, 'fact': 'I am building Arivu AI v2.0'},
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('I am building Arivu AI v2.0'), findsOneWidget);
    });
  });
}
