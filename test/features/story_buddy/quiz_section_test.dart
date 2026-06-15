import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:story_buddy/features/story_buddy/data/models/quiz_model.dart';
import 'package:story_buddy/features/story_buddy/presentation/widgets/quiz_section.dart';

// ─────────────────────────────────────────────────────────────────────────────
// QuizModel unit tests
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  // ── Fixtures ───────────────────────────────────────────────────────────────
  const canonicalJson = {
    'question': "What colour was Pip the Robot's lost gear?",
    'options': ['Red', 'Green', 'Blue', 'Yellow'],
    'answer': 'Blue',
  };

  const threeOptionsJson = {
    'question': 'How many legs does a spider have?',
    'options': ['6', '8', '10'],
    'answer': '8',
  };

  const fiveOptionsJson = {
    'question': 'Which planet is closest to the Sun?',
    'options': ['Earth', 'Mars', 'Mercury', 'Venus', 'Jupiter'],
    'answer': 'Mercury',
  };

  // ── QuizModel.fromJson ─────────────────────────────────────────────────────
  group('QuizModel.fromJson', () {
    test('parses all fields correctly', () {
      final model = QuizModel.fromJson(canonicalJson);
      expect(model.question, "What colour was Pip the Robot's lost gear?");
      expect(model.options, ['Red', 'Green', 'Blue', 'Yellow']);
      expect(model.answer, 'Blue');
    });

    test('toJson round-trips without data loss', () {
      final model = QuizModel.fromJson(canonicalJson);
      expect(model.toJson(), equals(canonicalJson));
    });

    test('accepts 3 options', () {
      final model = QuizModel.fromJson(threeOptionsJson);
      expect(model.options.length, 3);
    });

    test('accepts 5 options', () {
      final model = QuizModel.fromJson(fiveOptionsJson);
      expect(model.options.length, 5);
    });

    test('throws when fewer than 2 options are supplied', () {
      expect(
        () => QuizModel(
          question: 'Q?',
          options: ['Only one'],
          answer: 'Only one',
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  // ── QuizSection widget tests ───────────────────────────────────────────────
  group('QuizSection widget', () {
    Widget buildSubject(QuizModel quiz, {void Function(bool)? onCompleted}) {
      return MaterialApp(
        home: Scaffold(
          body: QuizSection(quiz: quiz, onCompleted: onCompleted),
        ),
      );
    }

    testWidgets('renders the question text', (tester) async {
      await tester.pumpWidget(
        buildSubject(QuizModel.fromJson(canonicalJson)),
      );
      expect(
        find.text("What colour was Pip the Robot's lost gear?"),
        findsOneWidget,
      );
    });

    testWidgets('renders exactly 4 option buttons for 4-option JSON',
        (tester) async {
      await tester.pumpWidget(
        buildSubject(QuizModel.fromJson(canonicalJson)),
      );
      // Each option is rendered as a Text inside a button
      for (final opt in ['Red', 'Green', 'Blue', 'Yellow']) {
        expect(find.text(opt), findsOneWidget);
      }
    });

    testWidgets('renders exactly 3 option buttons for 3-option JSON',
        (tester) async {
      await tester.pumpWidget(
        buildSubject(QuizModel.fromJson(threeOptionsJson)),
      );
      for (final opt in ['6', '8', '10']) {
        expect(find.text(opt), findsOneWidget);
      }
    });

    testWidgets('shows ✅ feedback after tapping the correct answer',
        (tester) async {
      await tester.pumpWidget(
        buildSubject(QuizModel.fromJson(canonicalJson)),
      );
      await tester.tap(find.text('Blue'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Amazing'), findsOneWidget);
    });

    testWidgets('shows ❌ feedback after tapping a wrong answer',
        (tester) async {
      await tester.pumpWidget(
        buildSubject(QuizModel.fromJson(canonicalJson)),
      );
      await tester.tap(find.text('Red'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Blue'), findsWidgets); // correct answer shown
    });

    testWidgets('onCompleted fires with true for correct answer',
        (tester) async {
      bool? result;
      await tester.pumpWidget(
        buildSubject(
          QuizModel.fromJson(canonicalJson),
          onCompleted: (v) => result = v,
        ),
      );
      await tester.tap(find.text('Blue'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('onCompleted fires with false for wrong answer', (tester) async {
      bool? result;
      await tester.pumpWidget(
        buildSubject(
          QuizModel.fromJson(canonicalJson),
          onCompleted: (v) => result = v,
        ),
      );
      await tester.tap(find.text('Green'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('second tap is ignored after answer is selected',
        (tester) async {
      int callCount = 0;
      await tester.pumpWidget(
        buildSubject(
          QuizModel.fromJson(canonicalJson),
          onCompleted: (_) => callCount++,
        ),
      );
      await tester.tap(find.text('Red'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blue')); // should be a no-op
      await tester.pumpAndSettle();
      expect(callCount, 1); // fired exactly once
    });
  });
}
