/// Lesson Model
/// Represents an educational lesson
class Lesson {
  final String id;
  final String title;
  final String description;
  final String content; // Markdown content
  final List<String> tags;
  final LessonCategory category;
  final int estimatedMinutes;
  final List<QuizQuestion>? quiz;
  final DateTime createdAt;
  final bool isCompleted;

  const Lesson({
    required this.id,
    required this.title,
    required this.description,
    required this.content,
    required this.tags,
    required this.category,
    required this.estimatedMinutes,
    this.quiz,
    required this.createdAt,
    this.isCompleted = false,
  });

  Lesson copyWith({
    String? id,
    String? title,
    String? description,
    String? content,
    List<String>? tags,
    LessonCategory? category,
    int? estimatedMinutes,
    List<QuizQuestion>? quiz,
    DateTime? createdAt,
    bool? isCompleted,
  }) {
    return Lesson(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      content: content ?? this.content,
      tags: tags ?? this.tags,
      category: category ?? this.category,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      quiz: quiz ?? this.quiz,
      createdAt: createdAt ?? this.createdAt,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Lesson Category
enum LessonCategory {
  basics,
  investing,
  budgeting,
  debt,
  goals,
  advanced,
}

/// Quiz Question
class QuizQuestion {
  final String id;
  final String question;
  final List<QuizAnswer> answers;
  final int correctAnswerIndex;

  const QuizQuestion({
    required this.id,
    required this.question,
    required this.answers,
    required this.correctAnswerIndex,
  });
}

/// Quiz Answer
class QuizAnswer {
  final String id;
  final String text;

  const QuizAnswer({
    required this.id,
    required this.text,
  });
}
