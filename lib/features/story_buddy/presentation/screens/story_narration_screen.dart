import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:story_buddy/features/story_buddy/data/models/quiz_model.dart';
import 'package:story_buddy/features/story_buddy/domain/entities/narration_state.dart';
import 'package:story_buddy/features/story_buddy/presentation/widgets/quiz_section.dart';
import 'package:story_buddy/features/story_buddy/providers/narration_notifier.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Sample quiz wired to Pip's story
// ─────────────────────────────────────────────────────────────────────────────
const _kPipQuizJson = {
  'question': "What colour was Pip the Robot's lost gear?",
  'options': ['Red', 'Green', 'Blue', 'Yellow'],
  'answer': 'Blue',
};

// ─────────────────────────────────────────────────────────────────────────────
// StoryNarrationScreen
// ─────────────────────────────────────────────────────────────────────────────

/// Full-screen story experience that:
///   1. Shows the story illustration and text.
///   2. Starts TTS narration when the child taps the play button.
///   3. Reacts to [NarrationAudioFinished] to slide the quiz upward.
///   4. Propagates the quiz result back to [NarrationNotifier.completeWithQuiz].
///
/// ### Animation strategy (low-RAM friendly)
/// The quiz panel uses a single [SlideTransition] driven by an
/// [AnimationController] that is triggered imperatively when the Riverpod
/// state changes.  Only ONE additional layer is composited for the slide —
/// no Opacity layers, no Hero — keeping GPU memory usage minimal on 3 GB
/// Android devices.
class StoryNarrationScreen extends ConsumerStatefulWidget {
  const StoryNarrationScreen({super.key});

  static const routeName = '/story-narration';

  @override
  ConsumerState<StoryNarrationScreen> createState() =>
      _StoryNarrationScreenState();
}

class _StoryNarrationScreenState extends ConsumerState<StoryNarrationScreen>
    with SingleTickerProviderStateMixin {
  // ── Slide-up animation ─────────────────────────────────────────────────────

  late final AnimationController _slideController;
  late final Animation<Offset> _slideAnimation;

  // Track whether we've already triggered the slide to avoid re-triggering on
  // every rebuild (Riverpod ref.listen fires once per state change, but this
  // is a safety guard).
  bool _quizVisible = false;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    // Quiz starts off-screen below, slides up to its natural position.
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),   // 100 % of widget height below screen
      end: Offset.zero,            // resting position
    ).animate(
      CurvedAnimation(
        parent: _slideController,
        // EaseOutQuart: fast initial movement that decelerates smoothly —
        // reads as "snapping into place" which kids respond well to.
        curve: Curves.easeOutQuart,
      ),
    );
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  // ── TTS state listener ─────────────────────────────────────────────────────

  /// Watches [narrationNotifierProvider] and fires the slide animation the
  /// instant the state becomes [NarrationAudioFinished].
  void _onStateChanged(NarrationState? previous, NarrationState next) {
    if (next is NarrationAudioFinished && !_quizVisible) {
      _quizVisible = true;
      _slideController.forward();
    }
    if (next is NarrationIdle) {
      // Reset slide when the notifier is reset (e.g. replay).
      _quizVisible = false;
      _slideController.reverse();
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // ref.listen fires _onStateChanged on every new emission without
    // rebuilding the whole widget tree — keeps the slide trigger lean.
    ref.listen<NarrationState>(narrationNotifierProvider, _onStateChanged);

    final narrationState = ref.watch(narrationNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: Stack(
          children: [
            // ── Background + story content (always present) ──────────────
            _StoryPanel(narrationState: narrationState),

            // ── Quiz panel: off-screen until audioFinished ───────────────
            Align(
              alignment: Alignment.bottomCenter,
              child: SlideTransition(
                position: _slideAnimation,
                child: _QuizPanel(
                  quiz: QuizModel.fromJson(_kPipQuizJson),
                  onAnswered: (wasCorrect) {
                    ref
                        .read(narrationNotifierProvider.notifier)
                        .completeWithQuiz(wasCorrect: wasCorrect);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _StoryPanel — the narration content area
// ─────────────────────────────────────────────────────────────────────────────

class _StoryPanel extends ConsumerWidget {
  const _StoryPanel({required this.narrationState});

  final NarrationState narrationState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Illustration placeholder ───────────────────────────────────────
        Expanded(
          flex: 5,
          child: Container(
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [Color(0xFF16213E), Color(0xFF0F3460)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4ECDC4).withValues(alpha: 0.3),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const _RobotIllustration(),
          ),
        ),

        // ── Story text ─────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontSize: narrationState is NarrationPlaying ? 16 : 15,
              color: narrationState is NarrationPlaying
                  ? Colors.white
                  : Colors.white60,
              fontWeight: narrationState is NarrationPlaying
                  ? FontWeight.w600
                  : FontWeight.w400,
              height: 1.6,
            ),
            child: Text(kPipStoryText),
          ),
        ),

        // ── Controls ───────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: _NarrationControls(narrationState: narrationState),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _NarrationControls — play / loading / status indicator
// ─────────────────────────────────────────────────────────────────────────────

class _NarrationControls extends ConsumerWidget {
  const _NarrationControls({required this.narrationState});

  final NarrationState narrationState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (narrationState) {
      NarrationIdle() => _PlayButton(
          onTap: () =>
              ref.read(narrationNotifierProvider.notifier).startNarration(),
        ),

      NarrationLoading() => const _StatusChip(
          icon: '⏳',
          label: 'Getting ready…',
          color: Color(0xFFFFD93D),
        ),

      NarrationPlaying(text: final _) => Row(
          children: [
            const _WaveformIndicator(),
            const SizedBox(width: 12),
            Expanded(
              child: _StatusChip(
                icon: '🔊',
                label: 'Listen carefully!',
                color: const Color(0xFF4ECDC4),
              ),
            ),
          ],
        ),

      NarrationAudioFinished(narrationText: final _) => const _StatusChip(
          icon: '📖',
          label: 'Now answer the question!',
          color: Color(0xFF6BCB77),
        ),

      NarrationSuccess(wasQuizCorrect: final correct) => _StatusChip(
          icon: correct ? '🏆' : '💪',
          label: correct ? 'Brilliant work!' : 'Keep practising!',
          color: correct ? const Color(0xFFFFD93D) : const Color(0xFFFF6B6B),
        ),

      NarrationError(message: final msg) => _StatusChip(
          icon: '⚠️',
          label: 'Oops: $msg',
          color: const Color(0xFFFF6B6B),
        ),
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _QuizPanel — slides up from the bottom
// ─────────────────────────────────────────────────────────────────────────────

class _QuizPanel extends StatelessWidget {
  const _QuizPanel({
    required this.quiz,
    required this.onAnswered,
  });

  final QuizModel quiz;
  final void Function(bool) onAnswered;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8F9FF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 32,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: QuizSection(
              quiz: quiz,
              onCompleted: onAnswered,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small decorative sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4ECDC4), Color(0xFF45B7D1)],
          ),
          borderRadius: BorderRadius.circular(50),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4ECDC4).withValues(alpha: 0.5),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
            SizedBox(width: 8),
            Text(
              'Hear the Story!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final String icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated dot-wave indicator shown while TTS is speaking.
/// Three dots animate with staggered delays — GPU-friendly (only Transform).
class _WaveformIndicator extends StatefulWidget {
  const _WaveformIndicator();

  @override
  State<_WaveformIndicator> createState() => _WaveformIndicatorState();
}

class _WaveformIndicatorState extends State<_WaveformIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final delay = i * 0.18;
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = ((_ctrl.value - delay) % 1.0).clamp(0.0, 1.0);
            final scale = 1.0 + 0.6 * (0.5 - (t - 0.5).abs()) * 2;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 8,
              height: 8 * scale,
              decoration: BoxDecoration(
                color: const Color(0xFF4ECDC4),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          },
        );
      }),
    );
  }
}

/// Pip the Robot — a simple vector-style illustration drawn with Canvas.
class _RobotIllustration extends StatelessWidget {
  const _RobotIllustration();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PipRobotPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _PipRobotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final bodyPaint = Paint()..color = const Color(0xFF4ECDC4);
    final accentPaint = Paint()..color = const Color(0xFF45B7D1);
    final eyePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = const Color(0xFF1A1A2E);
    final gearPaint = Paint()
      ..color = const Color(0xFF2ECC71)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    // Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 20), width: 80, height: 90),
        const Radius.circular(18),
      ),
      bodyPaint,
    );

    // Head
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy - 45), width: 68, height: 58),
        const Radius.circular(14),
      ),
      accentPaint,
    );

    // Left eye
    canvas.drawCircle(Offset(cx - 16, cy - 47), 11, eyePaint);
    canvas.drawCircle(Offset(cx - 16, cy - 47), 5, pupilPaint);

    // Right eye
    canvas.drawCircle(Offset(cx + 16, cy - 47), 11, eyePaint);
    canvas.drawCircle(Offset(cx + 16, cy - 47), 5, pupilPaint);

    // Antenna
    final antennaPaint = Paint()
      ..color = const Color(0xFFFFD93D)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(cx, cy - 74), Offset(cx, cy - 90), antennaPaint);
    canvas.drawCircle(Offset(cx, cy - 93), 5,
        Paint()..color = const Color(0xFFFFD93D));

    // Left arm
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx - 52, cy + 10), width: 16, height: 50),
        const Radius.circular(8),
      ),
      bodyPaint,
    );

    // Right arm
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx + 52, cy + 10), width: 16, height: 50),
        const Radius.circular(8),
      ),
      bodyPaint,
    );

    // Lost gear (dashed circle on the right, shown as question mark area)
    gearPaint.color = const Color(0xFFFFD93D).withValues(alpha: 0.6);
    canvas.drawCircle(Offset(cx + 52, cy + 10), 14, gearPaint);
    final qStyle = TextStyle(
      color: const Color(0xFFFFD93D).withValues(alpha: 0.8),
      fontSize: 14,
      fontWeight: FontWeight.bold,
    );
    final qPainter = TextPainter(
      text: TextSpan(text: '?', style: qStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    qPainter.paint(
        canvas, Offset(cx + 52 - qPainter.width / 2, cy + 10 - qPainter.height / 2));

    // Legs
    final legPaint = Paint()..color = const Color(0xFF45B7D1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx - 22, cy + 82), width: 22, height: 40),
        const Radius.circular(8),
      ),
      legPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx + 22, cy + 82), width: 22, height: 40),
        const Radius.circular(8),
      ),
      legPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
