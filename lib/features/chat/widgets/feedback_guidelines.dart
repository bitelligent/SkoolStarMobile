import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/app_chip.dart';
import 'package:skoolzstar/data/repositories/feedback_guidelines_repository.dart';
import 'package:skoolzstar/features/chat/cubit/feedback_guidelines_cubit.dart';

/// Whether [message] already has a line for the guideline [title].
bool guidelineCovered(String message, String title) =>
    message.toLowerCase().contains('${title.toLowerCase()}:');

/// [message] with a new line for [title] to fill in, or `null` when it is
/// already covered or the result would pass [maxLength].
String? addGuideline(String message, String title, {int? maxLength}) {
  if (guidelineCovered(message, title)) return null;
  final gap = message.isEmpty || message.endsWith('\n') ? '' : '\n';
  final next = '$message$gap$title: ';
  return maxLength != null && next.length > maxLength ? null : next;
}

/// What [message] still needs before it can be sent, or `null` when it is
/// ready. Guideline headings with nothing written under them are not feedback.
String? feedbackProblem(String message, {int minLength = 1}) {
  if (message.trim().length < minLength) return 'Write a message to send.';
  final onlyHeadings = message
      .split('\n')
      .map((line) => line.trim())
      .every((line) => line.isEmpty || line.endsWith(':'));
  return onlyHeadings ? 'Write something after the headings to send.' : null;
}

/// The points the institute wants every subject feedback to cover, as one
/// slim row of chips above the message field. Tapping a chip starts a line for
/// it in [controller]; a chip shows a tick once the message has that line.
/// Shows nothing while loading or when the school set no guidelines, so it
/// never takes room it has nothing to fill.
class FeedbackGuidelines extends StatefulWidget {
  const FeedbackGuidelines({
    required this.controller,
    this.maxLength,
    super.key,
  });

  /// The message field the guidelines help to fill.
  final TextEditingController controller;

  /// The message field's character limit, if it has one.
  final int? maxLength;

  @override
  State<FeedbackGuidelines> createState() => _FeedbackGuidelinesState();
}

class _FeedbackGuidelinesState extends State<FeedbackGuidelines> {
  late final FeedbackGuidelinesCubit _cubit = FeedbackGuidelinesCubit(
    context.read<FeedbackGuidelinesRepository>(),
  )..load();

  bool _expanded = true;

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _add(String title) {
    final c = widget.controller;
    final next = addGuideline(c.text, title, maxLength: widget.maxLength);
    if (next == null) return;
    c.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FeedbackGuidelinesCubit, FeedbackGuidelinesState>(
      bloc: _cubit,
      builder: (context, state) {
        if (state.loading) return const SizedBox.shrink();
        if (state.failed) return _Retry(onRetry: _cubit.load);
        if (state.titles.isEmpty) return const SizedBox.shrink();
        return ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => _Panel(
            titles: state.titles,
            message: widget.controller.text,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
            onAdd: _add,
          ),
        );
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.titles,
    required this.message,
    required this.expanded,
    required this.onToggle,
    required this.onAdd,
  });

  final List<String> titles;
  final String message;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    final primary = context.brand.primary;
    final covered = titles.where((t) => guidelineCovered(message, t)).length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        6,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: primary.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            label: 'Feedback guidelines, $covered of ${titles.length} covered',
            child: ExcludeSemantics(
              child: InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.tips_and_updates_rounded,
                        size: 16,
                        color: primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Guidelines · tap to add',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '$covered/${titles.length}',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: covered == titles.length
                              ? AppColors.success
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Icon(
                        expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                        color: AppColors.iconSubtle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (expanded) ...[
            const SizedBox(height: 4),
            // One line however many guidelines there are: it scrolls instead
            // of pushing the message field down.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final t in titles) ...[
                    AppChip(
                      label: t,
                      color: primary,
                      dense: true,
                      showCheck: true,
                      selected: guidelineCovered(message, t),
                      onTap: () => onAdd(t),
                    ),
                    if (t != titles.last) const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(
        Icons.tips_and_updates_outlined,
        size: 16,
        color: AppColors.iconSubtle,
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          'Guidelines could not be loaded.',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ),
      TextButton(
        onPressed: onRetry,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          minimumSize: const Size(0, 32),
        ),
        child: const Text('Retry'),
      ),
    ],
  );
}
