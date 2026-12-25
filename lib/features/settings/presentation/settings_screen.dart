// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:arivu_ai/features/assistant/models/voice_config.dart';
import 'package:arivu_ai/features/assistant/service/whisper_stt_service.dart';
import 'package:arivu_ai/features/chat/service/chat_database.dart';
import 'package:arivu_ai/features/chat/service/local_ai_service.dart';
import 'package:arivu_ai/features/model/models/inference_config.dart';
import 'package:arivu_ai/features/settings/presentation/benchmark_screen.dart';
import 'package:arivu_ai/features/settings/presentation/manage_models_screen.dart';
import 'package:arivu_ai/features/settings/presentation/memory_manager_screen.dart';
import 'package:arivu_ai/provider/theme_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final LocalAiService? aiService;

  const SettingsScreen({super.key, this.aiService});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final LocalAiService _aiService;
  final FlutterTts _previewTts = FlutterTts();
  List<Map<String, String>> _availableVoices = [];
  bool _isPreviewingVoice = false;
  bool _isWhisperDownloaded = false;
  bool _isDownloadingWhisper = false;

  @override
  void initState() {
    super.initState();
    _aiService = widget.aiService ?? LocalAiService.instance;
    _aiService.addListener(_onServiceChanged);
    _loadVoices();
    _checkWhisperStatus();
  }

  Future<void> _checkWhisperStatus() async {
    final ready = await WhisperSttService.instance.isModelDownloaded();
    if (mounted) {
      setState(() => _isWhisperDownloaded = ready);
    }
  }

  Future<void> _downloadWhisperModel() async {
    if (_isDownloadingWhisper) return;
    setState(() => _isDownloadingWhisper = true);
    try {
      await WhisperSttService.instance.downloadModel();
      await _checkWhisperStatus();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Offline Whisper STT model downloaded & verified!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not download Whisper model: $e'),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloadingWhisper = false);
      }
    }
  }

  Future<void> _deleteWhisperModel() async {
    await WhisperSttService.instance.deleteModel();
    await _checkWhisperStatus();
    if (_aiService.voiceConfig.sttEngine == SttEngine.embeddedWhisper) {
      await _aiService.updateVoiceConfig(
        _aiService.voiceConfig.copyWith(sttEngine: SttEngine.systemOnDevice),
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _loadVoices() async {
    try {
      final raw = await _previewTts.getVoices;
      if (raw is List) {
        final parsed = <Map<String, String>>[];
        for (final item in raw) {
          if (item is Map) {
            final name = item['name']?.toString() ?? '';
            final locale = item['locale']?.toString() ?? '';
            if (name.isNotEmpty &&
                locale.toLowerCase().startsWith('en') &&
                !name.toLowerCase().contains('network')) {
              parsed.add({'name': name, 'locale': locale});
            }
          }
        }
        if (mounted && parsed.isNotEmpty) {
          setState(() {
            _availableVoices = parsed.take(15).toList();
          });
        }
      }
    } catch (_) {
      // Safe fallback on platforms/tests without native TTS engine
    }
  }

  Future<void> _previewVoice() async {
    if (_isPreviewingVoice) {
      await _previewTts.stop();
      if (mounted) setState(() => _isPreviewingVoice = false);
      return;
    }
    setState(() => _isPreviewingVoice = true);
    try {
      await _aiService.voiceConfig.applyToTts(_previewTts);
      _previewTts.setCompletionHandler(() {
        if (mounted) setState(() => _isPreviewingVoice = false);
      });
      await _previewTts.speak(
        'Hello! I am Arivu AI, your private offline voice assistant.',
      );
    } catch (_) {
      if (mounted) setState(() => _isPreviewingVoice = false);
    }
  }

  @override
  void dispose() {
    _previewTts.stop();
    _aiService.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  String _formatBytes(int bytes) {
    final mb = bytes / (1024 * 1024);
    if (mb >= 1000) {
      return '${(mb / 1024).toStringAsFixed(2)} GB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  String _tempLabel(double temp) {
    if (temp <= 0.2) return 'Strict';
    if (temp <= 0.5) return 'Balanced';
    return 'Creative';
  }

  @override
  Widget build(BuildContext context) {
    final currentTheme = ref.watch(themeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeModel = _aiService.activeModel;
    final inferenceConfig = _aiService.inferenceConfig;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // APPEARANCE SECTION
          Text(
            'APPEARANCE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.system,
                    groupValue: currentTheme,
                    title: const Text('System Default'),
                    subtitle: const Text('Follows system dark/light mode'),
                    secondary: const Icon(Icons.settings_brightness_rounded),
                    onChanged: (mode) {
                      if (mode != null) {
                        ref.read(themeProvider.notifier).setTheme(mode);
                      }
                    },
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.light,
                    groupValue: currentTheme,
                    title: const Text('Light Mode'),
                    subtitle: const Text('Clean and bright theme'),
                    secondary: const Icon(Icons.light_mode_rounded),
                    onChanged: (mode) {
                      if (mode != null) {
                        ref.read(themeProvider.notifier).setTheme(mode);
                      }
                    },
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.dark,
                    groupValue: currentTheme,
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Deep OLED dark theme'),
                    secondary: const Icon(Icons.dark_mode_rounded),
                    onChanged: (mode) {
                      if (mode != null) {
                        ref.read(themeProvider.notifier).setTheme(mode);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // AI MODEL & STORAGE MANAGEMENT SECTION
          Text(
            'AI MODEL & STORAGE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  // Active Model Info Tile
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.memory_rounded,
                        color: Color(0xFF10B981),
                      ),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            activeModel.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Active',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: FutureBuilder<int>(
                      future: _aiService.getTotalModelsSizeBytes(),
                      builder: (context, snapshot) {
                        final total = snapshot.data ?? 0;
                        return Text(
                          'Size: ${activeModel.sizeFormatted} • Total models on disk: ${_formatBytes(total)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        );
                      },
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                  // Navigation to Manage & Delete Models Screen
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_mode_rounded,
                        color: Color(0xFF6366F1),
                      ),
                    ),
                    title: const Text(
                      'Manage & Delete Models',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Switch models or delete downloaded files to free space',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ManageModelsScreen(aiService: _aiService),
                        ),
                      );
                      if (mounted) {
                        setState(() {});
                      }
                    },
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                  // Navigation to In-App Benchmark Screen
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.speed_rounded,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                    title: const Text(
                      'Benchmark My Phone',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Measure real-world tokens/sec and latency on this device',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              BenchmarkScreen(aiService: _aiService),
                        ),
                      );
                    },
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                  // Navigation to Personal Memory Manager (v2.0)
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.psychology_rounded,
                        color: Color(0xFF8B5CF6),
                      ),
                    ),
                    title: const Text(
                      'Personal Memory',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      _aiService.memoryEnabled
                          ? 'Active — View, add, or forget saved local facts'
                          : 'Paused — Tap to manage saved local facts',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              MemoryManagerScreen(aiService: _aiService),
                        ),
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // INFERENCE PARAMETERS SECTION
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'INFERENCE PARAMETERS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              TextButton(
                onPressed: () async {
                  await _aiService.updateInferenceConfig(InferenceConfig.defaults);
                  if (mounted) setState(() {});
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Reset Defaults',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6366F1)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // CPU THREADS
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'CPU Generation Threads',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${inferenceConfig.numberOfThreads} Threads',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF6366F1),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'More threads yield higher tokens/sec on multi-core CPUs; lower threads save battery.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [1, 2, 4, 6, 8].map((threads) {
                            final isSelected = inferenceConfig.numberOfThreads == threads;
                            return ChoiceChip(
                              label: Text('$threads'),
                              selected: isSelected,
                              selectedColor: const Color(0xFF6366F1),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (_) async {
                                await _aiService.updateInferenceConfig(
                                  inferenceConfig.copyWith(numberOfThreads: threads),
                                );
                                if (mounted) setState(() {});
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),

                  // HARDWARE ACCELERATION (GPU OFFLOAD v2.0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Hardware Backend',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (inferenceConfig.useGpuAcceleration
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF6366F1))
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                inferenceConfig.useGpuAcceleration
                                    ? 'GPU Accelerated'
                                    : 'CPU Only',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: inferenceConfig.useGpuAcceleration
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFF6366F1),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Offload layers to mobile GPU (Vulkan/Metal) for faster tok/s. Automatically falls back to CPU if unsupported.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [false, true].map((useGpu) {
                            final isSelected =
                                inferenceConfig.useGpuAcceleration == useGpu;
                            return ChoiceChip(
                              label: Text(
                                useGpu ? 'GPU Accelerated' : 'CPU Only (Safe)',
                              ),
                              selected: isSelected,
                              selectedColor: useGpu
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF6366F1),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                        ? Colors.white70
                                        : const Color(0xFF334155)),
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              onSelected: (_) async {
                                await _aiService.updateInferenceConfig(
                                  inferenceConfig.copyWith(
                                    useGpuAcceleration: useGpu,
                                  ),
                                );
                                if (mounted) setState(() {});
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),

                  // SAMPLING TEMPERATURE
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Sampling Temperature',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${inferenceConfig.temperature.toStringAsFixed(2)} • ${_tempLabel(inferenceConfig.temperature)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lower values produce factual, strict answers. Higher values produce creative, varied phrasing.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        Slider(
                          value: inferenceConfig.temperature,
                          min: 0.0,
                          max: 1.0,
                          divisions: 20,
                          label: inferenceConfig.temperature.toStringAsFixed(2),
                          activeColor: const Color(0xFF10B981),
                          onChanged: (val) {
                            setState(() {
                              _aiService.updateInferenceConfig(
                                inferenceConfig.copyWith(
                                  temperature: double.parse(val.toStringAsFixed(2)),
                                ),
                              );
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),

                  // CONTEXT WINDOW SIZE
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Context Window Size',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${inferenceConfig.contextSize} Tokens',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Size of memory allocated for message history and document chunks.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [1024, 2048, 4096].map((ctx) {
                            final isSelected = inferenceConfig.contextSize == ctx;
                            final label = ctx == 1024 ? '1K (Eco)' : (ctx == 2048 ? '2K (Default)' : '4K (Deep)');
                            return ChoiceChip(
                              label: Text(label),
                              selected: isSelected,
                              selectedColor: const Color(0xFFF59E0B),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                                onSelected: (_) async {
                                  await _aiService.updateInferenceConfig(
                                    inferenceConfig.copyWith(contextSize: ctx),
                                  );
                                  if (ctx <= 1024) {
                                    _aiService.clearMemoryPressureFlag();
                                  }
                                  if (mounted) setState(() {});
                                },
                              );
                            }).toList(),
                          ),
                          if (_aiService.isHighRamConfiguration ||
                              _aiService.hasMemoryPressure) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: isDark ? 0.16 : 0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.memory_rounded,
                                    size: 16,
                                    color: Color(0xFFF59E0B),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _aiService.hasMemoryPressure
                                          ? 'Your device recently reported low memory. Consider switching to 1K (Eco) context or a lighter model for stability.'
                                          : '4K context or 1.5B+ models use more RAM (4 GB+ device recommended). Switch to 1K (Eco) if generation slows down.',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        height: 1.4,
                                        color: isDark
                                            ? const Color(0xFFFDE68A)
                                            : const Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),

                  // MAX GENERATION TOKENS
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Max Generation Tokens',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${inferenceConfig.maxTokens} Max Tokens',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF8B5CF6),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Maximum token length of a single response before stopping generation.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [128, 256, 512, 1024].map((tokens) {
                            final isSelected = inferenceConfig.maxTokens == tokens;
                            return ChoiceChip(
                              label: Text('$tokens'),
                              selected: isSelected,
                              selectedColor: const Color(0xFF8B5CF6),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? Colors.white70 : const Color(0xFF334155)),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (_) async {
                                await _aiService.updateInferenceConfig(
                                  inferenceConfig.copyWith(maxTokens: tokens),
                                );
                                if (mounted) setState(() {});
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // VOICE & AUDIO SETTINGS SECTION
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'VOICE & VISUALIZER',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  await _aiService.updateVoiceConfig(VoiceConfig.defaults);
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.restore_rounded, size: 16),
                label: const Text('Reset Voice', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: const Color(0xFF6366F1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final voiceConfig = _aiService.voiceConfig;
              return Material(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // SPEECH RATE
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Speech Rate',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${voiceConfig.speechRate.toStringAsFixed(2)}x',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF6366F1),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: voiceConfig.speechRate,
                              min: 0.25,
                              max: 1.0,
                              divisions: 15,
                              activeColor: const Color(0xFF6366F1),
                              onChanged: (val) async {
                                await _aiService.updateVoiceConfig(
                                  voiceConfig.copyWith(speechRate: val),
                                );
                                if (mounted) setState(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFE2E8F0),
                      ),
                      // VOICE PITCH
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Voice Pitch',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${voiceConfig.pitch.toStringAsFixed(2)}x',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: voiceConfig.pitch,
                              min: 0.5,
                              max: 1.5,
                              divisions: 10,
                              activeColor: const Color(0xFF10B981),
                              onChanged: (val) async {
                                await _aiService.updateVoiceConfig(
                                  voiceConfig.copyWith(pitch: val),
                                );
                                if (mounted) setState(() {});
                              },
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (_availableVoices.isNotEmpty)
                                  Expanded(
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        isExpanded: true,
                                        value: _availableVoices.any(
                                          (v) => v['name'] == voiceConfig.voiceName,
                                        )
                                            ? voiceConfig.voiceName
                                            : null,
                                        hint: const Text(
                                          'System Default Voice',
                                          style: TextStyle(fontSize: 13),
                                        ),
                                        items: [
                                          const DropdownMenuItem<String>(
                                            value: '',
                                            child: Text(
                                              'System Default Voice',
                                              style: TextStyle(fontSize: 13),
                                            ),
                                          ),
                                          ..._availableVoices.map(
                                            (v) => DropdownMenuItem<String>(
                                              value: v['name'],
                                              child: Text(
                                                '${v['name']} (${v['locale']})',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 13),
                                              ),
                                            ),
                                          ),
                                        ],
                                        onChanged: (selectedName) async {
                                          if (selectedName == null ||
                                              selectedName.isEmpty) {
                                            await _aiService.updateVoiceConfig(
                                              voiceConfig.copyWith(clearVoice: true),
                                            );
                                          } else {
                                            final match = _availableVoices
                                                .firstWhere((v) =>
                                                    v['name'] == selectedName);
                                            await _aiService.updateVoiceConfig(
                                              voiceConfig.copyWith(
                                                voiceName: match['name'],
                                                voiceLocale: match['locale'],
                                              ),
                                            );
                                          }
                                          if (mounted) setState(() {});
                                        },
                                      ),
                                    ),
                                  )
                                else
                                  Text(
                                    'Offline System Voice',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                const SizedBox(width: 10),
                                OutlinedButton.icon(
                                  onPressed: _previewVoice,
                                  icon: Icon(
                                    _isPreviewingVoice
                                        ? Icons.stop_rounded
                                        : Icons.volume_up_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    _isPreviewingVoice ? 'Stop' : 'Preview Voice',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFE2E8F0),
                      ),
                      // VOICE VISUALIZER THEME
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Voice Visualizer Theme',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Color palette for the animated orb and live waveform in Arivu Voice.',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: VoiceVisualizerTheme.values.map((theme) {
                                final isSelected =
                                    voiceConfig.visualizerTheme == theme;
                                return ChoiceChip(
                                  avatar: CircleAvatar(
                                    radius: 7,
                                    backgroundColor: theme.swatch,
                                  ),
                                  label: Text(theme.label),
                                  selected: isSelected,
                                  selectedColor:
                                      theme.swatch.withValues(alpha: 0.25),
                                  labelStyle: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                  onSelected: (_) async {
                                    await _aiService.updateVoiceConfig(
                                      voiceConfig.copyWith(
                                        visualizerTheme: theme,
                                      ),
                                    );
                                    if (mounted) setState(() {});
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFE2E8F0),
                      ),
                      // PREFERRED LANGUAGE (MULTILINGUAL v2.0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Preferred Language',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0EA5E9)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    voiceConfig.language.nativeLabel,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0EA5E9),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sets response language, speech recognition locale, and TTS voice locale.',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: AppLanguage.values.map((lang) {
                                final isSelected = voiceConfig.language == lang;
                                return ChoiceChip(
                                  label: Text(lang.nativeLabel),
                                  selected: isSelected,
                                  selectedColor: const Color(0xFF0EA5E9),
                                  labelStyle: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white70
                                            : const Color(0xFF334155)),
                                  ),
                                  onSelected: (_) async {
                                    await _aiService.updateVoiceConfig(
                                      voiceConfig.copyWith(
                                        language: lang,
                                        clearVoice: true,
                                      ),
                                    );
                                    if (mounted) setState(() {});
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFE2E8F0),
                      ),
                      // SPEECH RECOGNITION ENGINE (OFFLINE WHISPER v2.0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Speech Recognition Engine',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (voiceConfig.sttEngine ==
                                                SttEngine.embeddedWhisper
                                            ? const Color(0xFF10B981)
                                            : const Color(0xFF6366F1))
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    voiceConfig.sttEngine.label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: voiceConfig.sttEngine ==
                                              SttEngine.embeddedWhisper
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFF6366F1),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              voiceConfig.sttEngine.description,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: SttEngine.values.map((engine) {
                                final isSelected =
                                    voiceConfig.sttEngine == engine;
                                return ChoiceChip(
                                  label: Text(engine.label),
                                  selected: isSelected,
                                  selectedColor:
                                      engine == SttEngine.embeddedWhisper
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFF6366F1),
                                  labelStyle: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white70
                                            : const Color(0xFF334155)),
                                  ),
                                  onSelected: (_) async {
                                    await _aiService.updateVoiceConfig(
                                      voiceConfig.copyWith(sttEngine: engine),
                                    );
                                    if (mounted) setState(() {});
                                  },
                                );
                              }).toList(),
                            ),
                            if (voiceConfig.sttEngine ==
                                    SttEngine.embeddedWhisper ||
                                _isWhisperDownloaded) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (_isWhisperDownloaded) ...[
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 16,
                                      color: Color(0xFF10B981),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Whisper Tiny Ready Offline (${WhisperSttService.instance.modelSizeLabel})',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF10B981),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _deleteWhisperModel,
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(0xFFEF4444),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: const Text('Delete',
                                          style: TextStyle(fontSize: 12)),
                                    ),
                                  ] else ...[
                                    Expanded(
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF10B981),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                        ),
                                        onPressed: _isDownloadingWhisper
                                            ? null
                                            : _downloadWhisperModel,
                                        icon: _isDownloadingWhisper
                                            ? const SizedBox(
                                                width: 14,
                                                height: 14,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.download_rounded,
                                                size: 16,
                                              ),
                                        label: Text(
                                          _isDownloadingWhisper
                                              ? 'Downloading Whisper Tiny...'
                                              : 'Download Whisper Tiny (${WhisperSttService.instance.modelSizeLabel})',
                                          style: const TextStyle(fontSize: 12.5),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 32),

          // PRIVACY & DATA SECURITY SECTION
          Text(
            'PRIVACY & DATA SECURITY',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  // Guarantee Card
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified_user_rounded,
                            color: Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Zero-Cloud Offline Guarantee',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '• 100% on-device CPU inference\n• On-device speech recognition\n• Sandboxed local storage (No cloud backup)\n• Zero telemetry, trackers, or ads',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                  // Clear All Chat History Action
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.delete_forever_rounded,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                    title: const Text(
                      'Wipe All Chat History',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                    subtitle: const Text(
                      'Permanently delete all conversations from device storage',
                      style: TextStyle(fontSize: 12),
                    ),
                    onTap: () => _confirmWipeAllChatHistory(context),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // ABOUT ARIVU AI SECTION
          Text(
            'ABOUT ARIVU AI',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    color: Color(0xFF4F46E5),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '100% Offline & Private',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'All chat data and AI computation stay strictly on your device.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showResponsibleAiDialog(context),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.health_and_safety_rounded,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Responsible AI & Safety Guidelines',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'View ethical boundaries, crisis lifelines, and safety practices.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmWipeAllChatHistory(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 8),
            Text('Wipe All Conversations?'),
          ],
        ),
        content: const Text(
          'This will permanently delete all conversations and message history from your device. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Wipe All Data'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await ChatDatabase.instance.clearAllChatHistory();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All chat history wiped successfully.'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    }
  }

  void _showResponsibleAiDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.health_and_safety_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 10),
            Text('Responsible AI & Safety', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ethical Operating Principles',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 6),
              Text(
                '• Harm Refusal: Arivu AI strictly refuses assistance with dangerous, violent, illegal, or cyberattack activities.\n'
                '• Professional Boundaries: Arivu AI is not a doctor, lawyer, or financial planner. Never use it for medical diagnosis or legal representation.\n'
                '• Hallucination Awareness: As an offline model, answers can occasionally be inaccurate. Always verify critical facts.\n'
                '• Zero Cloud Egress: Your prompts, voice recordings, and files are processed strictly on your phone CPU and never leave your device.',
                style: TextStyle(fontSize: 12.5, height: 1.5),
              ),
              SizedBox(height: 16),
              Text(
                '24/7 Crisis Support Lifelines',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 6),
              Text(
                'If you or someone you know is in distress, free confidential help is available 24/7:\n'
                '• India: 14416 (Tele-MANAS) / +91 9152987821 (Vandrevala)\n'
                '• US / Canada: 988 (Suicide & Crisis Lifeline)\n'
                '• UK: 111 (NHS Mental Health)\n'
                '• International: findahelpline.com\n'
                '• Emergency: 112 (EU/India) / 911 (US)',
                style: TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }
}

// Keep backwards-compatibility in case imported as SeetingsScreen
typedef SeetingsScreen = SettingsScreen;
