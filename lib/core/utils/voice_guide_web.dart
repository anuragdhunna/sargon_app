import 'dart:js_interop';

import 'package:flutter/foundation.dart';

@JS('speechSynthesis')
external _SpeechSynthesis? get _speechSynthesis;

@JS('SpeechSynthesisUtterance')
extension type _SpeechSynthesisUtterance._(JSObject _) implements JSObject {
  external factory _SpeechSynthesisUtterance(String text);
  external set lang(String value);
  external set rate(double value);
  external set voice(_SpeechSynthesisVoice value);
  external set onend(JSFunction? value);
  external set onerror(JSFunction? value);
}

@JS('SpeechSynthesisVoice')
extension type _SpeechSynthesisVoice._(JSObject _) implements JSObject {
  external String get lang;
  external String get name;
}

extension type _SpeechSynthesis._(JSObject _) implements JSObject {
  external void speak(_SpeechSynthesisUtterance utterance);
  external void cancel();
  external JSArray<_SpeechSynthesisVoice> getVoices();
}

/// Retained while speaking so Safari does not GC the active utterance mid-play.
_SpeechSynthesisUtterance? _activeUtterance;

/// Whether browser speech synthesis is available.
bool get isVoiceGuideSupported => _speechSynthesis != null;

/// Triggers lazy browser voice loading (needed on iOS Safari before first tap).
void primeVoiceGuide() {
  try {
    _speechSynthesis?.getVoices();
  } catch (_) {
    // Ignore browser speech synthesis warm-up errors.
  }
}

/// Speaks [text] using the browser Web Speech API (`window.speechSynthesis`).
///
/// On browsers without a Punjabi (`pa*`) voice (such as iOS Safari), passing
/// Gurmukhi script to a Hindi voice produces silence. When [lang] starts with
/// `pa` and no `pa*` voice is available, this speaks [fallbackText] using
/// [fallbackLang] (`hi-IN`) instead and returns `true` (also invoking
/// [onFallbackUsed]).
bool speakVoiceGuide(
  String text, {
  String lang = 'hi-IN',
  String? fallbackText,
  String fallbackLang = 'hi-IN',
  VoidCallback? onDone,
  VoidCallback? onFallbackUsed,
}) {
  final synth = _speechSynthesis;
  if (synth == null) {
    onDone?.call();
    return false;
  }

  try {
    synth.cancel();
    _activeUtterance = null;

    final voices = synth.getVoices().toDart;
    final requestedPrefix = lang.toLowerCase().split('-').first;
    final exactVoice = _findMatchingVoice(voices, lang);
    final useFallback =
        exactVoice == null &&
        requestedPrefix == 'pa' &&
        fallbackText != null &&
        fallbackText.isNotEmpty;

    final textToSpeak = useFallback ? fallbackText : text;
    final targetLang = useFallback ? fallbackLang : lang;
    final chosenVoice = useFallback
        ? _findFallbackVoice(voices, fallbackLang)
        : (exactVoice ?? _findFallbackVoice(voices, lang));

    final utterance = _SpeechSynthesisUtterance(textToSpeak)
      ..lang = chosenVoice?.lang ?? targetLang
      ..rate = 0.95;

    if (chosenVoice != null) {
      utterance.voice = chosenVoice;
    }

    void handleComplete() {
      if (_activeUtterance != utterance) return;
      _activeUtterance = null;
      onDone?.call();
    }

    utterance.onend = (() => handleComplete()).toJS;
    utterance.onerror = (() => handleComplete()).toJS;

    _activeUtterance = utterance;
    synth.speak(utterance);

    if (useFallback) {
      onFallbackUsed?.call();
    }
    return useFallback;
  } catch (_) {
    _activeUtterance = null;
    onDone?.call();
    return false;
  }
}

/// Stops any active speech synthesis playback.
void stopVoiceGuide() {
  _activeUtterance = null;
  try {
    _speechSynthesis?.cancel();
  } catch (_) {
    // Ignore browser speech synthesis cancellation errors.
  }
}

_SpeechSynthesisVoice? _findMatchingVoice(
  List<_SpeechSynthesisVoice> voices,
  String lang,
) {
  if (voices.isEmpty) return null;
  final target = lang.toLowerCase();
  final prefix = target.split('-').first;

  for (final candidate in <String>[target, prefix]) {
    final isExact = candidate.contains('-');
    for (final voice in voices) {
      final vLang = voice.lang.toLowerCase();
      if (isExact ? vLang == candidate : vLang.startsWith(candidate)) {
        return voice;
      }
    }
  }
  return null;
}

_SpeechSynthesisVoice? _findFallbackVoice(
  List<_SpeechSynthesisVoice> voices,
  String preferredLang,
) {
  if (voices.isEmpty) return null;
  final target = preferredLang.toLowerCase();
  final prefix = target.split('-').first;

  final candidates = <String>[
    target,
    prefix,
    if (prefix != 'hi') ...const ['hi-in', 'hi'],
    ...const ['en-in', 'en'],
  ];

  for (final candidate in candidates) {
    final isExact = candidate.contains('-');
    for (final voice in voices) {
      final vLang = voice.lang.toLowerCase();
      if (isExact ? vLang == candidate : vLang.startsWith(candidate)) {
        return voice;
      }
    }
  }
  return null;
}
