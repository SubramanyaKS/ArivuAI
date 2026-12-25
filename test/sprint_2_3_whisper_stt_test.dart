import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:arivu_ai/features/assistant/models/voice_config.dart';
import 'package:arivu_ai/features/assistant/service/whisper_stt_service.dart';

void main() {
  group('Sprint 2.3 — Offline Whisper STT & VoiceConfig Unit Tests', () {
    test('SttEngine parses valid and unknown IDs safely', () {
      expect(SttEngine.fromId('system'), equals(SttEngine.systemOnDevice));
      expect(SttEngine.fromId('whisper'), equals(SttEngine.embeddedWhisper));
      expect(SttEngine.fromId('invalid'), equals(SttEngine.systemOnDevice));
      expect(SttEngine.fromId(null), equals(SttEngine.systemOnDevice));
    });

    test('VoiceConfig serializes and restores SttEngine cleanly', () {
      const cfg = VoiceConfig(
        speechRate: 0.55,
        pitch: 1.0,
        language: AppLanguage.hindi,
        sttEngine: SttEngine.embeddedWhisper,
      );

      final restored = VoiceConfig.fromJson(cfg.toJson());
      expect(restored.sttEngine, equals(SttEngine.embeddedWhisper));
      expect(restored.language, equals(AppLanguage.hindi));
      expect(restored.language.whisperLangCode, equals('hi'));
    });

    test('AppLanguage maps whisperLangCode accurately for all languages', () {
      expect(AppLanguage.english.whisperLangCode, equals('en'));
      expect(AppLanguage.kannada.whisperLangCode, equals('kn'));
      expect(AppLanguage.hindi.whisperLangCode, equals('hi'));
      expect(AppLanguage.tamil.whisperLangCode, equals('ta'));
      expect(AppLanguage.telugu.whisperLangCode, equals('te'));
      expect(AppLanguage.spanish.whisperLangCode, equals('es'));
    });

    test('WhisperSttService.computePcm16Rms returns 0 for silence and scales loud PCM16', () {
      // Empty / silence
      expect(WhisperSttService.computePcm16Rms(Uint8List(0)), equals(0.0));
      expect(WhisperSttService.computePcm16Rms(Uint8List(64)), equals(0.0));

      // Loud 16-bit PCM signal (+/- 16000)
      final loudBytes = Uint8List(64);
      final bd = ByteData.sublistView(loudBytes);
      for (var i = 0; i < 32; i++) {
        bd.setInt16(i * 2, i.isEven ? 16000 : -16000, Endian.little);
      }
      final rms = WhisperSttService.computePcm16Rms(loudBytes);
      expect(rms, greaterThan(0.5));
      expect(rms, lessThanOrEqualTo(1.0));
    });
  });
}
