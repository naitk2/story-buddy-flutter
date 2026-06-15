/// Sealed class representing every possible state of the story narration.
///
/// Using a sealed class (Dart 3+) instead of a plain enum gives each state
/// its own payload, enables exhaustive pattern-matching in the UI, and makes
/// it impossible to forget handling a new state variant at compile time.
///
/// State machine:
///
///   idle ──► loading ──► playing ──► audioFinished ──► success
///     ▲                                                    │
///     └────────────────── reset() ────────────────────────┘
///
///   Any state can transition to [NarrationError] on an unexpected exception.
sealed class NarrationState {
  const NarrationState();
}

/// Initial state — TTS not yet started, quiz hidden.
final class NarrationIdle extends NarrationState {
  const NarrationIdle();
}

/// TTS engine is initialising / buffering — show a spinner or loading anim.
final class NarrationLoading extends NarrationState {
  const NarrationLoading();
}

/// TTS engine is actively speaking — show a waveform or pause button.
final class NarrationPlaying extends NarrationState {
  const NarrationPlaying({required this.text});

  /// The full text currently being narrated.
  final String text;
}

/// TTS finished speaking. This is the trigger to slide the quiz into view.
///
/// Carrying [narrationText] lets the UI display a recap or subtitle if needed.
final class NarrationAudioFinished extends NarrationState {
  const NarrationAudioFinished({required this.narrationText});

  final String narrationText;
}

/// Terminal success state — quiz has been answered, session complete.
final class NarrationSuccess extends NarrationState {
  const NarrationSuccess({required this.wasQuizCorrect});

  final bool wasQuizCorrect;
}

/// Error state — carries a human-readable message.
final class NarrationError extends NarrationState {
  const NarrationError({required this.message});

  final String message;
}
