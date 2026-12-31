import 'package:flutter/foundation.dart';

/// No-op voice guide implementation for non-web platforms.
///
/// Returns `true` if [fallbackText] was spoken instead of [text].
bool speakVoiceGuide(
  String text, {
  String lang = 'hi-IN',
  String? fallbackText,
  String fallbackLang = 'hi-IN',
  VoidCallback? onDone,
  VoidCallback? onFallbackUsed,
}) {
  onDone?.call();
  return false;
}

/// No-op stop implementation for non-web platforms.
void stopVoiceGuide() {}

/// No-op voice warm-up for non-web platforms.
void primeVoiceGuide() {}

/// Whether browser speech synthesis is supported on the current platform.
bool get isVoiceGuideSupported => false;
