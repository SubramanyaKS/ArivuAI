import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:whisper_ggml/whisper_ggml.dart';
import '../../chat/service/keep_alive_service.dart';

/// 100% Air-Gapped On-Device Speech-to-Text Service powered by `whisper.cpp`
/// (`whisper_ggml`) and 16 kHz mono PCM16 audio capture (`record`).
///
/// Works completely offline with zero dependency on Google Speech Services.
class WhisperSttService {
  WhisperSttService._();

  static final WhisperSttService instance = WhisperSttService._();

  static const WhisperModel defaultModel = WhisperModel.tiny;

  final WhisperController _controller = WhisperController();
  final AudioRecorder _recorder = AudioRecorder();

  WhisperLiveSession? _activeSession;
  StreamSubscription<String>? _partialSub;
  StreamController<Uint8List>? _pcmForwarder;
  StreamSubscription<Uint8List>? _recorderSub;

  bool _isDownloading = false;
  bool get isDownloading => _isDownloading;

  bool get isListening => _activeSession != null;

  /// Human-readable size of the default Whisper Tiny model (~74.1 MB).
  String get modelSizeLabel =>
      '${(defaultModel.sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  /// Checks whether the Whisper Tiny GGML weights are cached and valid on disk.
  Future<bool> isModelDownloaded() async {
    try {
      final path = await _controller.getPath(defaultModel);
      final file = File(path);
      if (!await file.exists()) return false;
      final len = await file.length();
      return len == defaultModel.sizeBytes;
    } catch (_) {
      return false;
    }
  }

  /// Downloads and SHA-256 verifies the Whisper Tiny model for offline STT.
  Future<void> downloadModel() async {
    if (_isDownloading) return;
    _isDownloading = true;
    try {
      await KeepAliveService.instance.runProtected(
        () => _controller.downloadModel(defaultModel),
        title: 'Arivu AI — Downloading Whisper STT',
        text: 'Downloading offline speech model ($modelSizeLabel)...',
      );
    } finally {
      _isDownloading = false;
    }
  }

  /// Deletes the cached Whisper model file from local storage to free ~74 MB.
  Future<bool> deleteModel() async {
    await cancelListening();
    try {
      await _controller.releaseModel();
    } catch (_) {}

    try {
      final path = await _controller.getPath(defaultModel);
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
    } catch (e) {
      debugPrint('[WHISPER] Failed to delete model: $e');
    }
    return false;
  }

  /// Starts a live 16 kHz mono PCM16 recording session fed directly into
  /// `whisper.cpp`, emitting partial transcripts and live RMS audio levels.
  Future<void> startListening({
    String lang = 'en',
    required void Function(String partialText) onPartial,
    void Function(double normalizedLevel)? onSoundLevel,
  }) async {
    await cancelListening();

    final hasPerm = await _recorder.hasPermission();
    if (!hasPerm) {
      throw StateError('Microphone permission was denied.');
    }

    if (!await isModelDownloaded()) {
      throw StateError(
        'Offline Whisper model is not downloaded yet. Download it in Settings → VOICE & VISUALIZER.',
      );
    }

    final pcmStream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );

    final forwarder = StreamController<Uint8List>();
    _pcmForwarder = forwarder;

    _recorderSub = pcmStream.listen(
      (chunk) {
        if (!forwarder.isClosed) {
          forwarder.add(chunk);
        }
        if (onSoundLevel != null) {
          onSoundLevel(computePcm16Rms(chunk));
        }
      },
      onError: (Object err) {
        debugPrint('[WHISPER] Recorder stream error: $err');
      },
      onDone: () {
        if (!forwarder.isClosed) {
          forwarder.close();
        }
      },
    );

    final session = await _controller.transcribeLive(
      model: defaultModel,
      pcm16Stream: forwarder.stream,
      lang: lang,
      suppressNonSpeechTokens: true,
      keepModelLoaded: true,
    );
    _activeSession = session;

    _partialSub = session.partials.listen((text) {
      final cleaned = text.trim();
      if (cleaned.isNotEmpty) {
        onPartial(cleaned);
      }
    });
  }

  /// Stops recording, finalizes Whisper decoding, and returns the full transcript.
  Future<String> stopListening() async {
    final session = _activeSession;
    _activeSession = null;

    await _stopRecorderOnly();
    await _partialSub?.cancel();
    _partialSub = null;

    if (session == null) return '';

    try {
      final finalText = await session.stop();
      return finalText.trim();
    } catch (e) {
      debugPrint('[WHISPER] Stop session error: $e');
      return '';
    }
  }

  /// Aborts any active recording/transcription session without waiting for output.
  Future<void> cancelListening() async {
    final session = _activeSession;
    _activeSession = null;

    await _stopRecorderOnly();
    await _partialSub?.cancel();
    _partialSub = null;

    if (session != null) {
      try {
        await session.stop();
      } catch (_) {}
    }
  }

  Future<void> _stopRecorderOnly() async {
    await _recorderSub?.cancel();
    _recorderSub = null;
    if (_pcmForwarder != null && !_pcmForwarder!.isClosed) {
      await _pcmForwarder!.close();
    }
    _pcmForwarder = null;
    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (_) {}
  }

  /// Releases the parked native Whisper model from RAM (e.g., on memory pressure).
  Future<void> releaseModel() async {
    try {
      await _controller.releaseModel();
    } catch (_) {}
  }

  /// Computes a normalized `[0.0, 1.0]` RMS amplitude from little-endian 16-bit PCM bytes
  /// to drive the Voice Assistant's live 24-band equalizer & glowing orb.
  static double computePcm16Rms(Uint8List pcm16Bytes) {
    if (pcm16Bytes.length < 2) return 0.0;
    final sampleCount = pcm16Bytes.length ~/ 2;
    final data = ByteData.sublistView(pcm16Bytes);
    double sumSquares = 0.0;

    for (var i = 0; i < sampleCount; i++) {
      final sample = data.getInt16(i * 2, Endian.little) / 32768.0;
      sumSquares += sample * sample;
    }

    final rms = math.sqrt(sumSquares / sampleCount);
    // Boost normal conversational speech RMS into a responsive 0.0 - 1.0 visualizer range
    return (rms * 4.5).clamp(0.0, 1.0);
  }
}
