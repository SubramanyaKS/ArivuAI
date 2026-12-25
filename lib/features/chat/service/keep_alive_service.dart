import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reference-counted bridge to Android's [InferenceKeepAliveService].
///
/// Keeps long on-device LLM generations and large GGUF model downloads alive
/// with a silent low-priority foreground notification if the user switches apps
/// or locks the screen. Safely acts as a no-op on non-Android platforms and tests.
class KeepAliveService {
  KeepAliveService._();

  static final KeepAliveService instance = KeepAliveService._();

  static const MethodChannel _channel =
      MethodChannel('com.subramanya.arivu_ai/keep_alive');

  int _activeOperations = 0;

  /// Number of currently protected background operations.
  int get activeOperations => _activeOperations;

  /// True while at least one keep-alive lock is held.
  bool get isActive => _activeOperations > 0;

  /// Acquires a keep-alive lock and starts/updates the Android foreground notification.
  Future<void> start({
    String title = 'Arivu AI',
    String text = 'Generating offline response...',
  }) async {
    _activeOperations++;
    if (kIsWeb || !Platform.isAndroid) return;

    try {
      await _channel.invokeMethod<bool>('start', {
        'title': title,
        'text': text,
      });
    } catch (e) {
      debugPrint('[KEEP_ALIVE] Start skipped: $e');
    }
  }

  /// Releases a keep-alive lock and stops the Android foreground service
  /// once all active operations have completed.
  Future<void> stop() async {
    if (_activeOperations > 0) {
      _activeOperations--;
    }
    if (_activeOperations > 0) return;
    if (kIsWeb || !Platform.isAndroid) return;

    try {
      await _channel.invokeMethod<bool>('stop');
    } catch (e) {
      debugPrint('[KEEP_ALIVE] Stop skipped: $e');
    }
  }

  /// Runs [action] while holding an Android foreground keep-alive lock,
  /// guaranteeing release even if [action] throws.
  Future<T> runProtected<T>(
    Future<T> Function() action, {
    String title = 'Arivu AI',
    String text = 'Running offline AI task...',
  }) async {
    await start(title: title, text: text);
    try {
      return await action();
    } finally {
      await stop();
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _activeOperations = 0;
  }
}
