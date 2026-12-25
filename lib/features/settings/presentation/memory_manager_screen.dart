import 'package:flutter/material.dart';
import '../../chat/service/chat_database.dart';
import '../../chat/service/local_ai_service.dart';

/// Opt-In Local Personal Memory Manager (v2.0).
/// Lets users toggle memory injection, add/delete individual facts, or clear all memories.
class MemoryManagerScreen extends StatefulWidget {
  const MemoryManagerScreen({
    super.key,
    required this.aiService,
    this.initialMemories,
  });

  final LocalAiService aiService;

  /// Optional pre-populated memories for unit/widget tests.
  final List<Map<String, dynamic>>? initialMemories;

  @override
  State<MemoryManagerScreen> createState() => _MemoryManagerScreenState();
}

class _MemoryManagerScreenState extends State<MemoryManagerScreen> {
  List<Map<String, dynamic>> _memories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialMemories != null) {
      _memories = List<Map<String, dynamic>>.from(widget.initialMemories!);
      _isLoading = false;
    } else {
      _loadMemories();
    }
  }

  Future<void> _loadMemories() async {
    setState(() => _isLoading = true);
    try {
      final rows = await ChatDatabase.instance.getMemories();
      if (!mounted) return;
      setState(() {
        _memories = rows;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showAddMemoryDialog() async {
    final controller = TextEditingController();
    final fact = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.psychology_rounded, color: Color(0xFF6366F1)),
            SizedBox(width: 8),
            Text('Add Personal Memory', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          minLines: 1,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'e.g. I am a Flutter developer based in Bengaluru',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
            ),
            onPressed: () {
              final text = controller.text.trim();
              Navigator.of(ctx).pop(text.isNotEmpty ? text : null);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (fact == null || !mounted) return;
    await ChatDatabase.instance.saveMemory(fact);
    await _loadMemories();
  }

  Future<void> _deleteMemory(int id) async {
    await ChatDatabase.instance.deleteMemory(id);
    if (!mounted) return;
    setState(() {
      _memories.removeWhere((m) => m['id'] == id);
    });
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Clear All Memories?'),
        content: const Text(
          'This will permanently delete all saved personal facts from your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ChatDatabase.instance.clearAllMemories();
      if (!mounted) return;
      setState(() => _memories.clear());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.aiService.memoryEnabled;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0A0F1E) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        elevation: 0.5,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Personal Memory',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '100% Local On-Device Profile',
              style: TextStyle(fontSize: 12, color: Color(0xFF10B981)),
            ),
          ],
        ),
        actions: [
          if (_memories.isNotEmpty)
            IconButton(
              tooltip: 'Clear all memories',
              onPressed: _confirmClearAll,
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: Color(0xFFEF4444)),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        onPressed: _showAddMemoryDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Memory'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Material(
              color: isDark ? const Color(0xFF131B2E) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                activeThumbColor: const Color(0xFF6366F1),
                title: const Text(
                  'Use Personal Memory in Chats',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                ),
                subtitle: const Text(
                  'Automatically reference your saved local facts across conversations.',
                  style: TextStyle(fontSize: 12),
                ),
                value: enabled,
                onChanged: (val) async {
                  await widget.aiService.setMemoryEnabled(val);
                  if (mounted) setState(() {});
                },
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _memories.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1)
                                      .withValues(alpha: isDark ? 0.18 : 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.psychology_rounded,
                                  size: 42,
                                  color: Color(0xFF6366F1),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No Saved Memories Yet',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Say "Remember that I am a Flutter developer" in chat, or tap Add Memory below. Everything stays strictly offline on your device.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: _memories.length,
                        itemBuilder: (context, index) {
                          final item = _memories[index];
                          final id = item['id'] as int;
                          final fact = item['fact'] as String? ?? '';
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            elevation: 0,
                            color:
                                isDark ? const Color(0xFF131B2E) : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1)
                                      .withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.bookmark_rounded,
                                  size: 18,
                                  color: Color(0xFF6366F1),
                                ),
                              ),
                              title: Text(
                                fact,
                                style: const TextStyle(fontSize: 14),
                              ),
                              trailing: IconButton(
                                tooltip: 'Forget this memory',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: Color(0xFF94A3B8),
                                ),
                                onPressed: () => _deleteMemory(id),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
