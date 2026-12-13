import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Selectable visual color themes for the Voice Assistant orb & equalizer.
enum VoiceVisualizerTheme {
  indigoPulse(
    id: 'indigo_pulse',
    label: 'Indigo Pulse',
    swatch: Color(0xFF6366F1),
  ),
  neonCyan(
    id: 'neon_cyan',
    label: 'Neon Cyan',
    swatch: Color(0xFF06B6D4),
  ),
  sunsetAmber(
    id: 'sunset_amber',
    label: 'Sunset Amber',
    swatch: Color(0xFFF59E0B),
  ),
  cyberpunkGreen(
    id: 'cyberpunk_green',
    label: 'Cyberpunk Green',
    swatch: Color(0xFF10B981),
  ),
  oledMonochrome(
    id: 'oled_monochrome',
    label: 'OLED Mono',
    swatch: Color(0xFF94A3B8),
  );

  final String id;
  final String label;
  final Color swatch;

  const VoiceVisualizerTheme({
    required this.id,
    required this.label,
    required this.swatch,
  });

  static VoiceVisualizerTheme fromId(String? id) {
    for (final theme in VoiceVisualizerTheme.values) {
      if (theme.id == id) return theme;
    }
    return VoiceVisualizerTheme.indigoPulse;
  }
}

/// Persisted user preferences for Text-to-Speech (TTS) and Voice Visualizer.
class VoiceConfig {
  final double speechRate;
  final double pitch;
  final String? voiceName;
  final String? voiceLocale;
  final VoiceVisualizerTheme visualizerTheme;

  const VoiceConfig({
    this.speechRate = 0.5,
    this.pitch = 1.0,
    this.voiceName,
    this.voiceLocale,
    this.visualizerTheme = VoiceVisualizerTheme.indigoPulse,
  });

  static const VoiceConfig defaults = VoiceConfig();

  VoiceConfig copyWith({
    double? speechRate,
    double? pitch,
    String? voiceName,
    String? voiceLocale,
    bool clearVoice = false,
    VoiceVisualizerTheme? visualizerTheme,
  }) {
    return VoiceConfig(
      speechRate: speechRate ?? this.speechRate,
      pitch: pitch ?? this.pitch,
      voiceName: clearVoice ? null : (voiceName ?? this.voiceName),
      voiceLocale: clearVoice ? null : (voiceLocale ?? this.voiceLocale),
      visualizerTheme: visualizerTheme ?? this.visualizerTheme,
    );
  }

  /// Applies this configuration to a [FlutterTts] instance safely.
  Future<void> applyToTts(FlutterTts tts) async {
    await tts.setVolume(1.0);
    await tts.setSpeechRate(speechRate.clamp(0.25, 1.0));
    await tts.setPitch(pitch.clamp(0.5, 1.5));
    if (voiceName != null &&
        voiceName!.isNotEmpty &&
        voiceLocale != null &&
        voiceLocale!.isNotEmpty) {
      await tts.setVoice({'name': voiceName!, 'locale': voiceLocale!});
    } else {
      await tts.setLanguage(voiceLocale ?? 'en-US');
    }
  }

  Map<String, dynamic> toJson() => {
        'speechRate': speechRate,
        'pitch': pitch,
        'voiceName': voiceName,
        'voiceLocale': voiceLocale,
        'visualizerTheme': visualizerTheme.id,
      };

  factory VoiceConfig.fromJson(Map<String, dynamic> json) {
    return VoiceConfig(
      speechRate: (json['speechRate'] as num?)?.toDouble().clamp(0.25, 1.0) ?? 0.5,
      pitch: (json['pitch'] as num?)?.toDouble().clamp(0.5, 1.5) ?? 1.0,
      voiceName: json['voiceName'] as String?,
      voiceLocale: json['voiceLocale'] as String?,
      visualizerTheme:
          VoiceVisualizerTheme.fromId(json['visualizerTheme'] as String?),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VoiceConfig &&
          runtimeType == other.runtimeType &&
          speechRate == other.speechRate &&
          pitch == other.pitch &&
          voiceName == other.voiceName &&
          voiceLocale == other.voiceLocale &&
          visualizerTheme == other.visualizerTheme;

  @override
  int get hashCode =>
      Object.hash(speechRate, pitch, voiceName, voiceLocale, visualizerTheme);
}
