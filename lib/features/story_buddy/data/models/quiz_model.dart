/// Data model for a single quiz question.
///
/// Parsed from JSON. The widget layer never touches raw maps directly.
///
/// ```json
/// {
///   "question": "What colour was Pip the Robot's lost gear?",
///   "options": ["Red", "Green", "Blue", "Yellow"],
///   "answer": "Blue"
/// }
/// ```
class QuizModel {
  const QuizModel({
    required this.question,
    required this.options,
    required this.answer,
  }) : assert(options.length >= 2, 'A quiz must have at least 2 options.');

  final String question;

  /// Dynamic list — can be 2, 3, 4, 5 … options without any widget changes.
  final List<String> options;

  /// The single correct option text (must match one entry in [options]).
  final String answer;

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    return QuizModel(
      question: json['question'] as String,
      options: List<String>.from(json['options'] as List),
      answer: json['answer'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'answer': answer,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuizModel &&
          other.question == question &&
          other.answer == answer);

  @override
  int get hashCode => Object.hash(question, answer);
}
