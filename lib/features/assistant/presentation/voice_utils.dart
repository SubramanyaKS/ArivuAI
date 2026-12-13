import 'package:flutter/material.dart';
import '../models/voice_config.dart';

enum AssistantState {
  idle,
  listening,
  thinking,
  speaking,
}

class VoiceUtils {
  VoiceUtils._();

  /// Checks if a streamed text snippet contains standard sentence endings.
  static bool containsSentenceEnding(String text) {
    return text.contains('.') || text.contains('?') || text.contains('!');
  }

  /// Strips formatting symbols like markdown asterisks, hashtags, and brackets
  /// so TTS reads clean, natural speech aloud.
  static String cleanSpokenText(String input) {
    return input
        .replaceAll(RegExp(r'\*+'), '')
        .replaceAll(RegExp(r'#+'), '')
        .replaceAll(RegExp(r'`+'), '')
        .replaceAll(RegExp(r'\[.*?\]'), '')
        .trim();
  }

  /// Returns orb gradient colors based on the current assistant state and visualizer theme.
  static List<Color> getGradients(
    AssistantState state,
    bool isDark, {
    VoiceVisualizerTheme theme = VoiceVisualizerTheme.indigoPulse,
  }) {
    switch (theme) {
      case VoiceVisualizerTheme.neonCyan:
        switch (state) {
          case AssistantState.idle:
            return const [Color(0xFF06B6D4), Color(0xFF0EA5E9), Color(0xFF3B82F6)];
          case AssistantState.listening:
            return const [Color(0xFF22D3EE), Color(0xFF06B6D4), Color(0xFF14B8A6)];
          case AssistantState.thinking:
            return const [Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFF06B6D4)];
          case AssistantState.speaking:
            return const [Color(0xFF00F5D4), Color(0xFF06B6D4), Color(0xFF0284C7)];
        }
      case VoiceVisualizerTheme.sunsetAmber:
        switch (state) {
          case AssistantState.idle:
            return const [Color(0xFFF59E0B), Color(0xFFF97316), Color(0xFFEC4899)];
          case AssistantState.listening:
            return const [Color(0xFFEF4444), Color(0xFFF97316), Color(0xFFFBBF24)];
          case AssistantState.thinking:
            return const [Color(0xFFFBBF24), Color(0xFFF59E0B), Color(0xFFFB7185)];
          case AssistantState.speaking:
            return const [Color(0xFFFB923C), Color(0xFFF43F5E), Color(0xFFF59E0B)];
        }
      case VoiceVisualizerTheme.cyberpunkGreen:
        switch (state) {
          case AssistantState.idle:
            return const [Color(0xFF10B981), Color(0xFF22C55E), Color(0xFF06B6D4)];
          case AssistantState.listening:
            return const [Color(0xFF4ADE80), Color(0xFF10B981), Color(0xFF84CC16)];
          case AssistantState.thinking:
            return const [Color(0xFFA3E635), Color(0xFF10B981), Color(0xFF14B8A6)];
          case AssistantState.speaking:
            return const [Color(0xFF34D399), Color(0xFF059669), Color(0xFF22D3EE)];
        }
      case VoiceVisualizerTheme.oledMonochrome:
        switch (state) {
          case AssistantState.idle:
            return isDark
                ? const [Color(0xFFE2E8F0), Color(0xFF94A3B8), Color(0xFF475569)]
                : const [Color(0xFF334155), Color(0xFF64748B), Color(0xFF0F172A)];
          case AssistantState.listening:
            return isDark
                ? const [Color(0xFFFFFFFF), Color(0xFFCBD5E1), Color(0xFF64748B)]
                : const [Color(0xFF0F172A), Color(0xFF475569), Color(0xFF94A3B8)];
          case AssistantState.thinking:
            return const [Color(0xFFCBD5E1), Color(0xFF64748B), Color(0xFF334155)];
          case AssistantState.speaking:
            return isDark
                ? const [Color(0xFFF8FAFC), Color(0xFF94A3B8), Color(0xFFE2E8F0)]
                : const [Color(0xFF1E293B), Color(0xFF475569), Color(0xFF0F172A)];
        }
      case VoiceVisualizerTheme.indigoPulse:
        switch (state) {
          case AssistantState.idle:
            return const [Color(0xFF6366F1), Color(0xFF8B5CF6), Color(0xFFEC4899)];
          case AssistantState.listening:
            return const [Color(0xFFEF4444), Color(0xFFF43F5E), Color(0xFFFB923C)];
          case AssistantState.thinking:
            return const [Color(0xFFF59E0B), Color(0xFFEAB308), Color(0xFF3B82F6)];
          case AssistantState.speaking:
            return const [Color(0xFF10B981), Color(0xFF06B6D4), Color(0xFF6366F1)];
        }
    }
  }

  /// Returns the accent theme color for the assistant state and visualizer theme.
  static Color getPrimaryColor(
    AssistantState state, {
    VoiceVisualizerTheme theme = VoiceVisualizerTheme.indigoPulse,
  }) {
    if (theme != VoiceVisualizerTheme.indigoPulse) {
      return theme.swatch;
    }
    switch (state) {
      case AssistantState.idle:
        return const Color(0xFF6366F1);
      case AssistantState.listening:
        return const Color(0xFFEF4444);
      case AssistantState.thinking:
        return const Color(0xFFF59E0B);
      case AssistantState.speaking:
        return const Color(0xFF10B981);
    }
  }

  /// Returns the center button icon for the assistant state.
  static IconData getButtonIcon(AssistantState state) {
    switch (state) {
      case AssistantState.idle:
        return Icons.mic_rounded;
      case AssistantState.listening:
        return Icons.stop_rounded;
      case AssistantState.thinking:
        return Icons.auto_awesome_rounded;
      case AssistantState.speaking:
        return Icons.graphic_eq_rounded;
    }
  }

  /// Returns user guidance tips matching the current assistant state.
  static String getSubtitleTip(AssistantState state) {
    switch (state) {
      case AssistantState.idle:
        return 'Tap orb to start speaking';
      case AssistantState.listening:
        return 'Tap to finish & process';
      case AssistantState.thinking:
        return 'Analyzing & preparing reply...';
      case AssistantState.speaking:
        return 'Tap orb to interrupt';
    }
  }
}

List<String> quickSuggestions = [
    'What can you do offline?',
    'Check battery status',
    'Remind me to drink water in 10 minutes',
    'Turn on flashlight',
];
