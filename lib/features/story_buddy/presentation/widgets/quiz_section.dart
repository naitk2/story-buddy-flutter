import 'package:flutter/material.dart';
import 'package:story_buddy/features/story_buddy/data/models/quiz_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Palette — bright, accessible colours that rotate per option index.
// Extracted as constants so a designer can swap them in one place.
// ─────────────────────────────────────────────────────────────────────────────
const _kOptionColors = [
  Color(0xFFFF6B6B), // coral-red
  Color(0xFF4ECDC4), // mint-teal
  Color(0xFF45B7D1), // sky-blue
  Color(0xFFFFA07A), // light-salmon
  Color(0xFF98D8C8), // seafoam
  Color(0xFFDDA0DD), // plum
];

const _kCorrectColor  = Color(0xFF2ECC71); // emerald ✓
const _kWrongColor    = Color(0xFFE74C3C); // red ✗
const _kNeutralText   = Color(0xFF2D3436);

// ─────────────────────────────────────────────────────────────────────────────
// QuizSection
// ─────────────────────────────────────────────────────────────────────────────

/// A self-contained, kid-friendly quiz widget.
///
/// Accepts a [QuizModel] that can have **any number of options ≥ 2** — the UI
/// adapts automatically via [ListView.builder]; no code changes are needed if
/// the JSON payload later carries 3 or 5 options.
///
/// Performance notes for low-end / 3 GB devices:
/// - Each option button carries a [ValueKey] so Flutter's reconciler can diff
///   and reuse render objects rather than rebuilding from scratch on state
///   changes (e.g. after an answer is tapped).
/// - State is kept in [_QuizSectionState] — a single `setState` triggers only
///   this subtree, not parent widgets.
/// - [ListView] is used instead of [Column] so the widget stays scrollable
///   when a question has many options, preventing overflow on small screens.
///
/// Usage:
/// ```dart
/// final json = {
///   "question": "What colour was Pip the Robot's lost gear?",
///   "options": ["Red", "Green", "Blue", "Yellow"],
///   "answer": "Blue"
/// };
/// QuizSection(
///   quiz: QuizModel.fromJson(json),
///   onCompleted: (wasCorrect) { /* navigate or award stars */ },
/// )
/// ```
class QuizSection extends StatefulWidget {
  const QuizSection({
    super.key,
    required this.quiz,
    this.onCompleted,
  });

  /// The quiz data parsed from JSON. Never hardcoded inside this widget.
  final QuizModel quiz;

  /// Called after the child taps an answer.
  /// [wasCorrect] is true when the tapped option matches [QuizModel.answer].
  final void Function(bool wasCorrect)? onCompleted;

  @override
  State<QuizSection> createState() => _QuizSectionState();
}

class _QuizSectionState extends State<QuizSection>
    with SingleTickerProviderStateMixin {
  /// The option the child tapped, or null if no answer yet.
  String? _selectedOption;

  late final AnimationController _bounceController;
  late final Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 0.95)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.95, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 30,
      ),
    ]).animate(_bounceController);
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _onOptionTapped(String option) {
    if (_selectedOption != null) return; // lock after first tap
    setState(() => _selectedOption = option);
    _bounceController.forward(from: 0);
    widget.onCompleted?.call(option == widget.quiz.answer);
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Color _buttonColor(int index, String option) {
    if (_selectedOption == null) {
      // Rotate through the bright palette; wraps safely for any option count.
      return _kOptionColors[index % _kOptionColors.length];
    }
    if (option == widget.quiz.answer) return _kCorrectColor;
    if (option == _selectedOption)    return _kWrongColor;
    // Unchosen, wrong options fade slightly.
    return _kOptionColors[index % _kOptionColors.length].withValues(alpha: 0.35);
  }

  String _trailingEmoji(String option) {
    if (_selectedOption == null) return '';
    if (option == widget.quiz.answer) return '  ✅';
    if (option == _selectedOption)    return '  ❌';
    return '';
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final quiz = widget.quiz;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        // Soft gradient backdrop — feels friendly, not clinical.
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF9F0), Color(0xFFE8F4FD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Question header ──────────────────────────────────────────────
          _QuestionHeader(question: quiz.question),
          const SizedBox(height: 20),

          // ── Options — dynamic list, adapts to any option count ───────────
          // ValueKey on the ListView itself ensures Flutter reuses the scroll
          // position widget when the parent tree rebuilds.
          ListView.builder(
            key: ValueKey<String>('options_${quiz.question}'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: quiz.options.length,
            itemBuilder: (context, index) {
              final option = quiz.options[index];

              // ValueKey per item lets Flutter diff individual buttons during
              // setState rather than rebuilding the entire list. Critical for
              // smooth 60 fps feedback on low-RAM devices.
              return Padding(
                key: ValueKey<String>('option_${quiz.question}_$option'),
                padding: const EdgeInsets.only(bottom: 12),
                child: _OptionButton(
                  label: '$option${_trailingEmoji(option)}',
                  color: _buttonColor(index, option),
                  isSelected: _selectedOption == option,
                  isAnswerRevealed: _selectedOption != null,
                  bounceAnimation: option == _selectedOption
                      ? _bounceAnimation
                      : null,
                  onTap: () => _onOptionTapped(option),
                ),
              );
            },
          ),

          // ── Feedback banner (appears after answer) ───────────────────────
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _selectedOption != null
                ? _FeedbackBanner(
                    key: const ValueKey('feedback_banner'),
                    isCorrect: _selectedOption == quiz.answer,
                    correctAnswer: quiz.answer,
                  )
                : const SizedBox.shrink(key: ValueKey('no_feedback')),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets (package-private — used only by QuizSection)
// ─────────────────────────────────────────────────────────────────────────────

class _QuestionHeader extends StatelessWidget {
  const _QuestionHeader({required this.question});

  final String question;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Star emoji acts as a visual anchor — familiar to kids.
        const Text('⭐', style: TextStyle(fontSize: 28)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            question,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _kNeutralText,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.isAnswerRevealed,
    required this.onTap,
    this.bounceAnimation,
  });

  final String label;
  final Color color;
  final bool isSelected;
  final bool isAnswerRevealed;
  final VoidCallback onTap;

  /// Non-null only for the tapped button — avoids running animations on every
  /// option simultaneously, saving GPU resources on low-end hardware.
  final Animation<double>? bounceAnimation;

  @override
  Widget build(BuildContext context) {
    Widget button = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isAnswerRevealed
            ? []
            : [
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isAnswerRevealed ? null : onTap,
          splashColor: Colors.white30,
          highlightColor: Colors.white10,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: isAnswerRevealed && !isSelected
                    ? Colors.white54
                    : Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
    );

    // Only wrap with ScaleTransition if this button is the tapped one.
    if (bounceAnimation != null) {
      button = ScaleTransition(scale: bounceAnimation!, child: button);
    }

    return button;
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    super.key,
    required this.isCorrect,
    required this.correctAnswer,
  });

  final bool isCorrect;
  final String correctAnswer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        decoration: BoxDecoration(
          color: isCorrect
              ? _kCorrectColor.withValues(alpha: 0.15)
              : _kWrongColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCorrect ? _kCorrectColor : _kWrongColor,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(
              isCorrect ? '🎉' : '🤔',
              style: const TextStyle(fontSize: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isCorrect
                    ? 'Amazing! That\'s right!'
                    : 'Not quite! The answer is "$correctAnswer".',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isCorrect ? _kCorrectColor : _kWrongColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
