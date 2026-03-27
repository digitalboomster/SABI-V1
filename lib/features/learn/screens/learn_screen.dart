import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/origin_card.dart';
import '../models/lesson.dart';
import '../services/lesson_service.dart';
import 'lesson_detail_screen.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  final LessonService _lessonService = LessonService();
  List<Lesson> _lessons = [];
  Map<String, bool> _progress = {};
  LessonCategory? _selectedCategory;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLessons();
  }

  Future<void> _loadLessons() async {
    setState(() => _isLoading = true);
    try {
      final lessons = await _lessonService.getLessons();
      final progress = await _lessonService.getProgress();
      setState(() {
        _lessons = lessons;
        _progress = progress;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredLessons = _selectedCategory != null
        ? _lessons.where((l) => l.category == _selectedCategory).toList()
        : _lessons;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Learn',
          style: AppTypography.titleLarge.copyWith(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Category Filter
                  SizedBox(
                    height: 50,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ),
                      children: [
                        _buildCategoryChip(
                          isDark,
                          null,
                          'All',
                        ),
                        ...LessonCategory.values.map((cat) =>
                            _buildCategoryChip(isDark, cat, _categoryName(cat))),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Lessons List
                  Expanded(
                    child: filteredLessons.isEmpty
                        ? Center(
                            child: Text(
                              'No lessons available',
                              style: AppTypography.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.screenPadding,
                            ),
                            itemCount: filteredLessons.length,
                            itemBuilder: (context, index) {
                              final lesson = filteredLessons[index];
                              final isCompleted = _progress[lesson.id] ?? false;
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: OriginCard(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => LessonDetailScreen(lesson: lesson),
                                      ),
                                    ).then((_) => _loadLessons());
                                  },
                                  padding: const EdgeInsets.all(
                                    AppSpacing.cardPadding,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: AppColors.gold
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          isCompleted
                                              ? Icons.check_circle_rounded
                                              : Icons.school_rounded,
                                          color: AppColors.gold,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              lesson.title,
                                              style: AppTypography.bodyMedium
                                                  .copyWith(
                                                color: isDark
                                                    ? AppColors.darkTextPrimary
                                                    : AppColors.textPrimary,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              lesson.description,
                                              style: AppTypography.bodySmall
                                                  .copyWith(
                                                color: isDark
                                                    ? AppColors
                                                        .darkTextSecondary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${lesson.estimatedMinutes} min • ${_categoryName(lesson.category)}',
                                              style: AppTypography.bodySmall
                                                  .copyWith(
                                                color: isDark
                                                    ? AppColors
                                                        .darkTextSecondary
                                                    : AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isCompleted)
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: AppColors.success,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildCategoryChip(
    bool isDark,
    LessonCategory? category,
    String label,
  ) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedCategory = selected ? category : null;
          });
        },
        selectedColor: AppColors.gold.withValues(alpha: 0.2),
        checkmarkColor: AppColors.gold,
      ),
    );
  }

  String _categoryName(LessonCategory category) {
    switch (category) {
      case LessonCategory.basics:
        return 'Basics';
      case LessonCategory.investing:
        return 'Investing';
      case LessonCategory.budgeting:
        return 'Budgeting';
      case LessonCategory.debt:
        return 'Debt';
      case LessonCategory.goals:
        return 'Goals';
      case LessonCategory.advanced:
        return 'Advanced';
    }
  }
}
