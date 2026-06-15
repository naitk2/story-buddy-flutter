import 'package:flutter/material.dart';
import 'package:story_buddy/features/story_buddy/data/models/quiz_model.dart';
import 'package:story_buddy/features/story_buddy/presentation/widgets/quiz_section.dart';

/// Minimal demo entrypoint — shows QuizSection with the canonical JSON payload.
///
/// Run this file directly to see the widget in isolation:
///   flutter run -t lib/features/story_buddy/presentation/widgets/quiz_section_demo.dart
void main() => runApp(const _QuizDemoApp());

class _QuizDemoApp extends StatelessWidget {
  const _QuizDemoApp();

  // ── The exact JSON from the spec ──────────────────────────────────────────
  static const Map<String, dynamic> _quizJson = {
    'question': "What colour was Pip the Robot's lost gear?",
    'options': ['Red', 'Green', 'Blue', 'Yellow'],
    'answer': 'Blue',
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Quiz Demo',
      theme: ThemeData(
        fontFamily: 'Nunito', // add google_fonts or asset font in pubspec
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4ECDC4)),
        useMaterial3: true,
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFFF0F4FF),
        appBar: AppBar(
          title: const Text('Story Buddy Quiz 🤖'),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Center(
          child: SingleChildScrollView(
            child: QuizSection(
              // Parse once at the call site — QuizSection never touches JSON.
              quiz: QuizModel.fromJson(_quizJson),
              onCompleted: (wasCorrect) {
                debugPrint(wasCorrect ? '✅ Correct!' : '❌ Wrong!');
                // Navigate, award stars, etc.
              },
            ),
          ),
        ),
      ),
    );
  }
}
