import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../../../widgets/origin_button.dart';
import '../models/lesson.dart';
import '../services/lesson_service.dart';

/// Lesson Detail Screen - Full lesson content view with quiz
class LessonDetailScreen extends StatefulWidget {
  final Lesson lesson;

  const LessonDetailScreen({super.key, required this.lesson});

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  final LessonService _lessonService = LessonService();
  final ScrollController _scrollController = ScrollController();
  bool _isCompleted = false;
  Map<int, int?> _quizAnswers = {}; // questionIndex -> selectedAnswerIndex
  bool _showQuizResults = false;

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.lesson.isCompleted;
    _loadCompletionStatus();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCompletionStatus() async {
    final progress = await _lessonService.getProgress();
    setState(() {
      _isCompleted = progress[widget.lesson.id] ?? false;
    });
  }

  Future<void> _markCompleted() async {
    await _lessonService.markCompleted(widget.lesson.id);
    setState(() {
      _isCompleted = true;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lesson completed! 🎉')),
      );
    }
  }

  void _submitQuiz() {
    if (widget.lesson.quiz == null) return;

    setState(() {
      _showQuizResults = true;
    });
  }

  int _getQuizScore() {
    if (widget.lesson.quiz == null) return 0;
    int correct = 0;
    for (int i = 0; i < widget.lesson.quiz!.length; i++) {
      if (_quizAnswers[i] == widget.lesson.quiz![i].correctAnswerIndex) {
        correct++;
      }
    }
    return correct;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.lesson.title,
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    _buildHeader(isDark),
                    const SizedBox(height: AppSpacing.lg),
                    _buildContent(isDark),
                    if (widget.lesson.quiz != null && widget.lesson.quiz!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxl),
                      _buildQuiz(isDark),
                    ],
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
            if (!_isCompleted)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: OriginButton(
                  text: 'Mark as Completed',
                  icon: Icons.check_circle_outline,
                  onPressed: _markCompleted,
                  isFullWidth: true,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isCompleted ? Icons.check_circle_rounded : Icons.school_rounded,
                  color: AppColors.brandPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.lesson.title,
                      style: AppTypography.titleLarge.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.lesson.description,
                      style: AppTypography.bodySmall.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _buildInfoChip(
                Icons.access_time,
                '${widget.lesson.estimatedMinutes} min',
                isDark,
              ),
              const SizedBox(width: AppSpacing.sm),
              _buildInfoChip(
                Icons.category,
                widget.lesson.category.name,
                isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(bool isDark) {
    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Markdown(
        data: widget.lesson.content,
        styleSheet: MarkdownStyleSheet(
          p: AppTypography.bodyMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
          h1: AppTypography.headlineSmall.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
          h2: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
          h3: AppTypography.titleMedium.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildQuiz(bool isDark) {
    if (widget.lesson.quiz == null || widget.lesson.quiz!.isEmpty) {
      return const SizedBox.shrink();
    }

    return OriginCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quiz',
            style: AppTypography.titleLarge.copyWith(
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ...widget.lesson.quiz!.asMap().entries.map((entry) {
            final index = entry.key;
            final question = entry.value;
            final isCorrect = _showQuizResults &&
                _quizAnswers[index] != null &&
                _quizAnswers[index] == question.correctAnswerIndex;
            final isWrong = _showQuizResults &&
                _quizAnswers[index] != null &&
                _quizAnswers[index] != question.correctAnswerIndex;

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${index + 1}. ${question.question}',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...question.answers.asMap().entries.map((answerEntry) {
                    final answerIndex = answerEntry.key;
                    final answer = answerEntry.value;
                    final isSelected = _quizAnswers[index] == answerIndex;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: InkWell(
                        onTap: _showQuizResults
                            ? null
                            : () {
                                setState(() {
                                  _quizAnswers[index] = answerIndex;
                                });
                              },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.brandPrimary.withOpacity(0.12)
                                : (isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceHigh),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isCorrect
                                  ? AppColors.success
                                  : isWrong
                                      ? AppColors.error
                                      : isSelected
                                          ? AppColors.brandPrimary
                                          : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                              width: isSelected || isCorrect || isWrong ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              if (isCorrect)
                                const Icon(Icons.check_circle, color: AppColors.success, size: 20)
                              else if (isWrong)
                                const Icon(Icons.cancel, color: AppColors.error, size: 20)
                              else
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.brandPrimary
                                          : (isDark ? AppColors.darkBorder : AppColors.borderLight),
                                    ),
                                    color: isSelected
                                        ? AppColors.brandPrimary
                                        : Colors.transparent,
                                  ),
                                  child: isSelected
                                      ? const Icon(Icons.check, color: Colors.white, size: 14)
                                      : null,
                                ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  answer.text,
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
          if (!_showQuizResults)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: OriginButton(
                text: 'Submit Quiz',
                onPressed: _quizAnswers.length == widget.lesson.quiz!.length
                    ? _submitQuiz
                    : null,
                isFullWidth: true,
              ),
            )
          else ...[
            const SizedBox(height: AppSpacing.md),
            OriginCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  Text(
                    'Quiz Score',
                    style: AppTypography.titleMedium.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${_getQuizScore()} / ${widget.lesson.quiz!.length}',
                    style: AppTypography.displaySmall.copyWith(
                      color: AppColors.brandPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${((_getQuizScore() / widget.lesson.quiz!.length) * 100).toStringAsFixed(0)}%',
                    style: AppTypography.bodyMedium.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
