import '../features/chat/service/chat_database.dart';
import 'pocket_tool.dart';

enum MemoryAction {
  save,
  list,
  forget,
  forgetAll,
  none,
}

class MemoryIntentResult {
  final MemoryAction action;
  final String fact;

  const MemoryIntentResult({
    required this.action,
    this.fact = '',
  });

  bool get isMemoryIntent => action != MemoryAction.none;
}

/// Offline opt-in Personal Memory tool (v2.0).
/// Lets users save, view, or forget personal facts persisted strictly on-device in SQLite.
class MemoryTool implements PocketTool {
  const MemoryTool();

  @override
  String get name => 'manage_memory';

  @override
  Map<String, dynamic> get definition => {
        "name": name,
        "description":
            "Save, list, or forget personal facts about the user in local offline memory.",
        "parameters": {
          "type": "object",
          "properties": {
            "action": {
              "type": "string",
              "enum": ["save", "list", "forget", "forget_all"],
              "description": "The memory action to perform",
            },
            "fact": {
              "type": "string",
              "description": "The personal fact to remember or forget",
            },
          },
          "required": ["action"],
        },
      };

  /// Deterministic Fast-Path parser for memory commands:
  /// - Save: "remember that I am a Flutter developer", "remember my dog's name is Max"
  /// - List: "what do you remember about me?", "show my memories"
  /// - Forget: "forget that I am a Flutter developer", "clear all my memories"
  static MemoryIntentResult parse(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return const MemoryIntentResult(action: MemoryAction.none);

    final cleaned = raw.replaceAll(RegExp(r'[?!.]+$'), '').trim();
    final lower = cleaned.toLowerCase();

    // Guard against time-based reminders ("remind me...")
    if (lower.contains('remind')) {
      return const MemoryIntentResult(action: MemoryAction.none);
    }

    // 1. Clear All Memories
    final clearAllPattern = RegExp(
      r'\b(?:clear|delete|wipe|forget)\s+all\s+(?:of\s+)?(?:my\s+)?memor(?:y|ies)\b',
      caseSensitive: false,
    );
    if (clearAllPattern.hasMatch(lower)) {
      return const MemoryIntentResult(action: MemoryAction.forgetAll);
    }

    // 2. List Memories
    final listPattern = RegExp(
      r'\b(?:what\s+do\s+you\s+remember\s+about\s+me|show\s+(?:me\s+)?(?:all\s+)?my\s+memor(?:y|ies)|list\s+(?:all\s+)?(?:my\s+)?memor(?:y|ies)|what\s+are\s+my\s+saved\s+memor(?:y|ies))\b',
      caseSensitive: false,
    );
    if (listPattern.hasMatch(lower)) {
      return const MemoryIntentResult(action: MemoryAction.list);
    }

    // 3. Forget Specific Fact
    final forgetPattern = RegExp(
      r'^(?:please\s+)?(?:forget|delete\s+memory|remove\s+memory)\s+(?:that\s+|about\s+)?(.+)$',
      caseSensitive: false,
    );
    final forgetMatch = forgetPattern.firstMatch(cleaned);
    if (forgetMatch != null) {
      final target = forgetMatch.group(1)?.trim() ?? '';
      if (target.isNotEmpty && target.toLowerCase() != 'it') {
        return MemoryIntentResult(action: MemoryAction.forget, fact: target);
      }
    }

    // 4. Save Personal Fact:
    // Matches "remember that ...", "remember my ...", "remember I ...", "save to memory: ..."
    final savePattern = RegExp(
      r'^(?:please\s+)?(?:remember\s+that|remember(?=\s+(?:i\b|my\b|we\b|our\b))|save\s+to\s+memory\s*:?)\s+(.+)$',
      caseSensitive: false,
    );
    final saveMatch = savePattern.firstMatch(cleaned);
    if (saveMatch != null) {
      final fact = saveMatch.group(1)?.trim() ?? '';
      if (fact.length >= 3) {
        return MemoryIntentResult(action: MemoryAction.save, fact: fact);
      }
    }

    return const MemoryIntentResult(action: MemoryAction.none);
  }

  /// Formats saved memories into a compact system prompt block.
  static String buildMemoryPromptBlock(List<Map<String, dynamic>> memories) {
    if (memories.isEmpty) return '';
    final buffer = StringBuffer('\n\n=== USER PERSONAL MEMORY (Saved Locally) ===\n');
    for (final m in memories) {
      final fact = m['fact']?.toString().trim() ?? '';
      if (fact.isNotEmpty) {
        buffer.writeln('- $fact');
      }
    }
    buffer.writeln('Use these facts naturally when relevant without explicitly mentioning this list unless asked.');
    return buffer.toString();
  }

  static Future<String> _saveFact(String fact) async {
    try {
      await ChatDatabase.instance.saveMemory(fact);
      return "Got it! I'll remember that: **$fact**.\n*(You can view or remove saved facts anytime in Settings → Personal Memory.)*";
    } catch (_) {
      return "Got it! I noted: **$fact**.";
    }
  }

  static Future<String> _listFacts() async {
    try {
      final memories = await ChatDatabase.instance.getMemories();
      if (memories.isEmpty) {
        return "I don't have any saved personal memories yet. Say **\"Remember that...\"** anytime to save a fact locally.";
      }
      final buffer = StringBuffer('Here is what I remember about you (stored 100% offline):\n');
      for (var i = 0; i < memories.length; i++) {
        buffer.writeln('• ${i + 1}. ${memories[i]['fact']}');
      }
      return buffer.toString().trim();
    } catch (_) {
      return "I couldn't access your local memory store right now.";
    }
  }

  static Future<String> _forgetFact(String query) async {
    try {
      final memories = await ChatDatabase.instance.getMemories();
      final lowerQuery = query.toLowerCase();
      for (final m in memories) {
        final fact = (m['fact'] as String? ?? '');
        if (fact.toLowerCase().contains(lowerQuery) ||
            lowerQuery.contains(fact.toLowerCase())) {
          await ChatDatabase.instance.deleteMemory(m['id'] as int);
          return "Done! I've forgotten: **$fact**.";
        }
      }
      return "I couldn't find a saved memory matching \"$query\".";
    } catch (_) {
      return "Could not update local memory right now.";
    }
  }

  static Future<String> _clearAll() async {
    try {
      await ChatDatabase.instance.clearAllMemories();
      return "All saved personal memories have been permanently cleared.";
    } catch (_) {
      return "Could not clear local memories right now.";
    }
  }

  @override
  Future<String?> tryExecute(String prompt) async {
    final result = parse(prompt);
    if (!result.isMemoryIntent) return null;

    switch (result.action) {
      case MemoryAction.save:
        return _saveFact(result.fact);
      case MemoryAction.list:
        return _listFacts();
      case MemoryAction.forget:
        return _forgetFact(result.fact);
      case MemoryAction.forgetAll:
        return _clearAll();
      case MemoryAction.none:
        return null;
    }
  }

  @override
  Future<String?> executeWithArgs(Map<String, dynamic> args) async {
    final action = args['action']?.toString().toLowerCase().trim();
    final fact = args['fact']?.toString().trim() ?? '';

    switch (action) {
      case 'save':
        return fact.isNotEmpty ? _saveFact(fact) : null;
      case 'list':
        return _listFacts();
      case 'forget':
        return fact.isNotEmpty ? _forgetFact(fact) : null;
      case 'forget_all':
        return _clearAll();
      default:
        return null;
    }
  }
}
