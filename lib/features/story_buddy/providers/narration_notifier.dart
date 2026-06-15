import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:story_buddy/features/story_buddy/domain/entities/narration_state.dart';

/// True when flutter_tts has a working native engine on this platform.
/// Supported: Android, iOS, web. Not supported: Windows, Linux, macOS desktop.
bool get _ttsSupported =>
    kIsWeb || Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

// ─────────────────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────────────────

/// The story text narrated by Pip's adventure.
///
/// Defined here so it is the single source of truth — the same constant is
/// used by the notifier when speaking and by the UI for display/subtitles.
const kPipStoryText =
    "Once upon a time, a clever little robot named Pip lost his shiny blue "
    "gear in the Whispering Woods...";

// ─────────────────────────────────────────────────────────────────────────────
// NarrationNotifier
// ─────────────────────────────────────────────────────────────────────────────

/// Manages the full lifecycle of a TTS narration session.
///
/// ### State transitions
/// ```
/// idle ──► loading ──► playing ──► audioFinished ──► success
///   ▲                                                    │
///   └────────────────────── reset() ────────────────────┘
/// ```
///
/// ### Usage
/// ```dart
/// // Start narration
/// ref.read(narrationNotifierProvider.notifier).startNarration();
///
/// // After quiz is answered
/// ref.read(narrationNotifierProvider.notifier).completeWithQuiz(wasCorrect: true);
///
/// // Reset for replay
/// ref.read(narrationNotifierProvider.notifier).reset();
/// ```
class NarrationNotifier extends StateNotifier<NarrationState> {
  NarrationNotifier() : super(const NarrationIdle());

  /// Lazily-created TTS instance. One instance per notifier lifetime.
  FlutterTts? _tts;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Initialises the TTS engine and begins speaking [kPipStoryText].
  ///
  /// Safe to call multiple times — ignores the call if already playing.
  Future<void> startNarration({String text = kPipStoryText}) async {
    // Guard: do nothing if already busy.
    if (state is NarrationLoading || state is NarrationPlaying) return;

    state = const NarrationLoading();

    if (!_ttsSupported) {
      // ── Desktop / unsupported platform simulation ──────────────────────────
      // Simulate the narration flow so the full UI (including the quiz slide-up)
      // is demo-able on Windows/Linux desktop without a native TTS engine.
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      state = NarrationPlaying(text: text);

      // Approximate speaking time: ~12 words at 0.48x rate ≈ 6 seconds.
      await Future.delayed(const Duration(seconds: 6));
      if (!mounted) return;
      state = NarrationAudioFinished(narrationText: text);
      return;
    }

    try {
      _tts ??= FlutterTts();
      await _configureTts(_tts!, text);
      await _tts!.speak(text);
      // State transitions to NarrationPlaying inside _configureTts handlers.
    } catch (e) {
      state = NarrationError(
        message: 'Could not start narration: ${e.toString()}',
      );
    }
  }

  /// Pauses an active narration. Resumes are not implemented here for brevity
  /// but [FlutterTts.pause] can be wired in the same pattern.
  Future<void> pause() async {
    if (state is! NarrationPlaying) return;
    await _tts?.pause();
    // Optionally emit a NarrationPaused state here.
  }

  /// Stops the TTS engine and resets to [NarrationIdle].
  Future<void> reset() async {
    await _tts?.stop();
    state = const NarrationIdle();
  }

  /// Called by the UI after the child answers the quiz.
  ///
  /// Transitions from [NarrationAudioFinished] → [NarrationSuccess].
  void completeWithQuiz({required bool wasCorrect}) {
    if (state is! NarrationAudioFinished) return;
    state = NarrationSuccess(wasQuizCorrect: wasCorrect);
  }

  // ── TTS Configuration ──────────────────────────────────────────────────────

  Future<void> _configureTts(FlutterTts tts, String text) async {
    // ── Engine settings optimised for a child's listening experience ──
    await tts.setLanguage('en-US');

    // Slightly slower than default so young listeners can follow easily.
    await tts.setSpeechRate(0.48);

    // Warm, higher pitch feels friendlier and less robotic.
    await tts.setPitch(1.15);

    // Comfortable volume — not jarring on device speakers.
    await tts.setVolume(1.0);

    // ── Lifecycle handlers ────────────────────────────────────────────────

    /// Fired the moment the TTS engine begins uttering the first word.
    tts.setStartHandler(() {
      // Guard: widget may have been disposed between speak() and the callback.
      if (!mounted) return;
      state = NarrationPlaying(text: text);
    });

    /// ★ KEY REQUIREMENT: setCompletionHandler fires when the engine finishes
    /// speaking the entire [text]. We transition to [NarrationAudioFinished]
    /// which the UI watches to slide the quiz into view.
    tts.setCompletionHandler(() {
      if (!mounted) return;
      state = NarrationAudioFinished(narrationText: text);
    });

    /// Handles mid-speech errors (e.g. audio focus stolen by another app).
    tts.setErrorHandler((message) {
      if (!mounted) return;
      state = NarrationError(message: message.toString());
    });

    /// Handles engine-level cancellation (e.g. user presses pause in the OS).
    tts.setCancelHandler(() {
      if (!mounted) return;
      // Re-arm to idle so the user can retry.
      state = const NarrationIdle();
    });
  }

  // ── Cleanup ────────────────────────────────────────────────────────────────

  @override
  void dispose() {
    // Stop speech and release the native TTS engine before the notifier dies.
    _tts?.stop();
    super.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Riverpod provider
// ─────────────────────────────────────────────────────────────────────────────

/// Global provider for [NarrationNotifier].
///
/// [autoDispose] ensures the TTS engine is released when the story screen
/// is popped — critical for freeing audio resources on 3 GB RAM devices.
final narrationNotifierProvider =
    StateNotifierProvider.autoDispose<NarrationNotifier, NarrationState>(
  (ref) => NarrationNotifier(),
);

// ─────────────────────────────────────────────────────────────────────────────
// Convenience derived providers
// ─────────────────────────────────────────────────────────────────────────────

/// True while TTS is actively speaking. Used to show/hide the pause button.
final isNarrationPlayingProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(narrationNotifierProvider) is NarrationPlaying,
);

/// True once the audio has finished. Watched by the UI to animate the quiz.
final isAudioFinishedProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(narrationNotifierProvider) is NarrationAudioFinished,
);

/// True when the session is fully done (quiz answered).
final isNarrationSuccessProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(narrationNotifierProvider) is NarrationSuccess,
);
