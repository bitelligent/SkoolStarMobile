import 'package:flutter/material.dart';
import 'package:skoolstar_teacher_module/core/theme/app_colors.dart';
import 'package:skoolstar_teacher_module/core/theme/app_spacing.dart';
import 'package:skoolstar_teacher_module/core/theme/app_text_styles.dart';
import 'package:skoolstar_teacher_module/core/widgets/app_card.dart';
import 'package:skoolstar_teacher_module/data/models/parent/student_subject.dart';

/// Horizontal row of coloured subject cards. Tapping one opens that
/// subject's progress report.
class SubjectStrip extends StatelessWidget {
  const SubjectStrip({
    required this.subjects,
    required this.onOpen,
    super.key,
  });

  final List<StudentSubject> subjects;
  final ValueChanged<StudentSubject> onOpen;

  static const double _height = 104;

  @override
  Widget build(BuildContext context) {
    if (subjects.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: AppSectionTitle(
            title: 'Subjects',
            icon: Icons.menu_book_rounded,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: _height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: subjects.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (_, i) => SubjectCard(
              subject: subjects[i],
              onTap: () => onOpen(subjects[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class SubjectCard extends StatelessWidget {
  const SubjectCard({required this.subject, required this.onTap, super.key});

  final StudentSubject subject;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = subject.color;
    final caption = [
      if (subject.groupName.isNotEmpty) subject.groupName,
      if (!subject.isMandatory) 'Optional',
    ].join(' · ');
    return Semantics(
      button: true,
      label: 'Open ${subject.name} progress',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 148,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            // A calm tint of the subject's colour; the colour itself only
            // marks the icon and the edge so a row of cards stays easy on
            // the eye.
            color: Color.alphaBlend(
              color.withValues(alpha: 0.08),
              AppColors.surface,
            ),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.auto_stories_rounded,
                          size: 16,
                          color: color,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: color.withValues(alpha: 0.8),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    subject.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (caption.isNotEmpty)
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
