import 'package:flutter_test/flutter_test.dart';
import 'package:arivu_ai/features/assistant/models/voice_config.dart';
import 'package:arivu_ai/features/assistant/presentation/voice_utils.dart';
import 'package:arivu_ai/features/chat/service/local_ai_service.dart';

void main() {
  group('VoiceConfig & VisualizerTheme Unit Tests', () {
    test('VoiceConfig initializes with sensible defaults', () {
      const cfg = VoiceConfig();
      expect(cfg.speechRate, equals(0.5));
      expect(cfg.pitch, equals(1.0));
      expect(cfg.voiceName, isNull);
      expect(cfg.visualizerTheme, equals(VoiceVisualizerTheme.indigoPulse));
    });

    test('VoiceConfig toJson and fromJson round-trip accurately with clamping', () {
      const original = VoiceConfig(
        speechRate: 0.75,
        pitch: 1.2,
        voiceName: 'en-us-x-sfg-local',
        voiceLocale: 'en-US',
        visualizerTheme: VoiceVisualizerTheme.neonCyan,
      );

      final restored = VoiceConfig.fromJson(original.toJson());
      expect(restored, equals(original));

      // Out-of-range JSON values clamp safely
      final clamped = VoiceConfig.fromJson({
        'speechRate': 5.0,
        'pitch': 0.1,
        'visualizerTheme': 'unknown_theme',
      });
      expect(clamped.speechRate, equals(1.0));
      expect(clamped.pitch, equals(0.5));
      expect(clamped.visualizerTheme, equals(VoiceVisualizerTheme.indigoPulse));
    });

    test('VoiceUtils returns valid 3-stop gradients for every theme and state', () {
      for (final theme in VoiceVisualizerTheme.values) {
        for (final state in AssistantState.values) {
          final darkGrad = VoiceUtils.getGradients(state, true, theme: theme);
          final lightGrad = VoiceUtils.getGradients(state, false, theme: theme);
          expect(darkGrad.length, equals(3));
          expect(lightGrad.length, equals(3));

          final primary = VoiceUtils.getPrimaryColor(state, theme: theme);
          expect(primary, isNotNull);
        }
      }
    });

    test('LocalAiService initializes with default VoiceConfig', () {
      final service = LocalAiService();
      expect(service.voiceConfig, equals(VoiceConfig.defaults));
    });
  });
}
