/// Conditional export for browser Web Speech API voice playback.
///
/// Uses `window.speechSynthesis` on Flutter Web and a safe no-op stub on
/// non-web platforms.
library;

export 'voice_guide_stub.dart'
    if (dart.library.js_interop) 'voice_guide_web.dart';
