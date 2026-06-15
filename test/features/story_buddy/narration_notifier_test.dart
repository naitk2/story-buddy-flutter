import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:story_buddy/features/story_buddy/domain/entities/narration_state.dart';
import 'package:story_buddy/features/story_buddy/providers/narration_notifier.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Creates a fresh [ProviderContainer] for each test.
ProviderContainer makeContainer() => ProviderContainer();

// ─────────────────────────────────────────────────────────────────────────────
// Tests
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  late ProviderContainer container;

  setUp(() {
    container = makeContainer();
  });

  tearDown(() {
    container.dispose();
  });

  // ── Initial state ──────────────────────────────────────────────────────────
  test('initial state is NarrationIdle', () {
    final state = container.read(narrationNotifierProvider);
    expect(state, isA<NarrationIdle>());
  });

  // ── reset() ───────────────────────────────────────────────────────────────
  test('reset() transitions any state back to NarrationIdle', () async {
    final notifier = container.read(narrationNotifierProvider.notifier);

    // Manually force a non-idle state — no TTS hardware needed.
    notifier.state = const NarrationAudioFinished(narrationText: kPipStoryText);
    expect(
      container.read(narrationNotifierProvider),
      isA<NarrationAudioFinished>(),
    );

    await notifier.reset();
    expect(container.read(narrationNotifierProvider), isA<NarrationIdle>());
  });

  // ── completeWithQuiz() ────────────────────────────────────────────────────
  group('completeWithQuiz()', () {
    test('transitions to NarrationSuccess(wasQuizCorrect: true)', () {
      final notifier = container.read(narrationNotifierProvider.notifier);

      notifier.state =
          const NarrationAudioFinished(narrationText: kPipStoryText);

      notifier.completeWithQuiz(wasCorrect: true);

      final state = container.read(narrationNotifierProvider);
      expect(state, isA<NarrationSuccess>());
      expect((state as NarrationSuccess).wasQuizCorrect, isTrue);
    });

    test('transitions to NarrationSuccess(wasQuizCorrect: false)', () {
      final notifier = container.read(narrationNotifierProvider.notifier);

      notifier.state =
          const NarrationAudioFinished(narrationText: kPipStoryText);

      notifier.completeWithQuiz(wasCorrect: false);

      final state = container.read(narrationNotifierProvider);
      expect((state as NarrationSuccess).wasQuizCorrect, isFalse);
    });

    test('is a no-op when not in NarrationAudioFinished state', () {
      final notifier = container.read(narrationNotifierProvider.notifier);

      // Start from idle — completeWithQuiz should be ignored.
      notifier.completeWithQuiz(wasCorrect: true);

      expect(container.read(narrationNotifierProvider), isA<NarrationIdle>());
    });
  });

  // ── Derived providers ─────────────────────────────────────────────────────
  group('derived providers', () {
    test('isNarrationPlayingProvider is true only in NarrationPlaying', () {
      final notifier = container.read(narrationNotifierProvider.notifier);

      expect(container.read(isNarrationPlayingProvider), isFalse);

      notifier.state = const NarrationPlaying(text: kPipStoryText);
      expect(container.read(isNarrationPlayingProvider), isTrue);

      notifier.state = const NarrationIdle();
      expect(container.read(isNarrationPlayingProvider), isFalse);
    });

    test('isAudioFinishedProvider is true only in NarrationAudioFinished', () {
      final notifier = container.read(narrationNotifierProvider.notifier);

      expect(container.read(isAudioFinishedProvider), isFalse);

      notifier.state =
          const NarrationAudioFinished(narrationText: kPipStoryText);
      expect(container.read(isAudioFinishedProvider), isTrue);
    });

    test('isNarrationSuccessProvider is true only in NarrationSuccess', () {
      final notifier = container.read(narrationNotifierProvider.notifier);

      notifier.state = const NarrationSuccess(wasQuizCorrect: true);
      expect(container.read(isNarrationSuccessProvider), isTrue);
    });
  });

  // ── State machine exhaustiveness check ────────────────────────────────────
  test('all NarrationState variants are distinct runtime types', () {
    final states = <NarrationState>[
      const NarrationIdle(),
      const NarrationLoading(),
      const NarrationPlaying(text: kPipStoryText),
      const NarrationAudioFinished(narrationText: kPipStoryText),
      const NarrationSuccess(wasQuizCorrect: true),
      const NarrationError(message: 'test error'),
    ];
    final types = states.map((s) => s.runtimeType).toSet();
    expect(types.length, 6,
        reason: 'Each state variant must be a distinct Dart type');
  });
}
