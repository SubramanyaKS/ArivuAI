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

/// Supported response & voice languages for Arivu AI (v2.0 Multilingual).
enum AppLanguage {
  english(code: 'en-US', label: 'English', nativeLabel: 'English'),
  kannada(code: 'kn-IN', label: 'Kannada', nativeLabel: 'ಕನ್ನಡ'),
  hindi(code: 'hi-IN', label: 'Hindi', nativeLabel: 'हिन्दी'),
  tamil(code: 'ta-IN', label: 'Tamil', nativeLabel: 'தமிழ்'),
  telugu(code: 'te-IN', label: 'Telugu', nativeLabel: 'తెలుగు'),
  spanish(code: 'es-ES', label: 'Spanish', nativeLabel: 'Español');

  final String code;
  final String label;
  final String nativeLabel;

  const AppLanguage({
    required this.code,
    required this.label,
    required this.nativeLabel,
  });

  /// Returns an optional system prompt instruction for non-English languages.
  String get systemInstruction {
    if (this == AppLanguage.english) return '';
    return '\nLanguage Preference: Respond naturally in $label ($nativeLabel) unless the user explicitly asks for another language.';
  }

  /// Returns the 2-letter ISO-639-1 language code for Whisper STT.
  String get whisperLangCode => code.split('-').first.toLowerCase();

  static AppLanguage fromCode(String? code) {
    for (final lang in AppLanguage.values) {
      if (lang.code == code) return lang;
    }
    return AppLanguage.english;
  }
}

/// Speech-to-Text engine backend (v2.0 Sprint 2.3).
enum SttEngine {
  systemOnDevice(
    id: 'system',
    label: 'System On-Device',
    description: 'Instant • 0 MB • Uses device speech pack',
  ),
  embeddedWhisper(
    id: 'whisper',
    label: 'Offline Whisper',
    description: '100% Air-Gapped • ~74 MB • Zero Google dependency',
  );

  final String id;
  final String label;
  final String description;

  const SttEngine({
    required this.id,
    required this.label,
    required this.description,
  });

  static SttEngine fromId(String? id) {
    for (final engine in SttEngine.values) {
      if (engine.id == id) return engine;
    }
    return SttEngine.systemOnDevice;
  }
}

/// Persisted user preferences for Text-to-Speech (TTS), Language, STT Engine, and Voice Visualizer.
class VoiceConfig {
  final double speechRate;
  final double pitch;
  final String? voiceName;
  final String? voiceLocale;
  final VoiceVisualizerTheme visualizerTheme;
  final AppLanguage language;
  final SttEngine sttEngine;

  const VoiceConfig({
    this.speechRate = 0.5,
    this.pitch = 1.0,
    this.voiceName,
    this.voiceLocale,
    this.visualizerTheme = VoiceVisualizerTheme.indigoPulse,
    this.language = AppLanguage.english,
    this.sttEngine = SttEngine.systemOnDevice,
  });

  static const VoiceConfig defaults = VoiceConfig();

  VoiceConfig copyWith({
    double? speechRate,
    double? pitch,
    String? voiceName,
    String? voiceLocale,
    bool clearVoice = false,
    VoiceVisualizerTheme? visualizerTheme,
    AppLanguage? language,
    SttEngine? sttEngine,
  }) {
    return VoiceConfig(
      speechRate: speechRate ?? this.speechRate,
      pitch: pitch ?? this.pitch,
      voiceName: clearVoice ? null : (voiceName ?? this.voiceName),
      voiceLocale: clearVoice ? null : (voiceLocale ?? this.voiceLocale),
      visualizerTheme: visualizerTheme ?? this.visualizerTheme,
      language: language ?? this.language,
      sttEngine: sttEngine ?? this.sttEngine,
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
      await tts.setLanguage(voiceLocale ?? language.code);
    }
  }

  Map<String, dynamic> toJson() => {
        'speechRate': speechRate,
        'pitch': pitch,
        'voiceName': voiceName,
        'voiceLocale': voiceLocale,
        'visualizerTheme': visualizerTheme.id,
        'language': language.code,
        'sttEngine': sttEngine.id,
      };

  factory VoiceConfig.fromJson(Map<String, dynamic> json) {
    return VoiceConfig(
      speechRate: (json['speechRate'] as num?)?.toDouble().clamp(0.25, 1.0) ?? 0.5,
      pitch: (json['pitch'] as num?)?.toDouble().clamp(0.5, 1.5) ?? 1.0,
      voiceName: json['voiceName'] as String?,
      voiceLocale: json['voiceLocale'] as String?,
      visualizerTheme:
          VoiceVisualizerTheme.fromId(json['visualizerTheme'] as String?),
      language: AppLanguage.fromCode(json['language'] as String?),
      sttEngine: SttEngine.fromId(json['sttEngine'] as String?),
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
          visualizerTheme == other.visualizerTheme &&
          language == other.language &&
          sttEngine == other.sttEngine;

  @override
  int get hashCode => Object.hash(
        speechRate,
        pitch,
        voiceName,
        voiceLocale,
        visualizerTheme,
        language,
        sttEngine,
      );
}
