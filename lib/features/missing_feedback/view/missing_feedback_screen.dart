import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/app_empty_state.dart';
import 'package:skoolzstar/core/widgets/app_form_field.dart';
import 'package:skoolzstar/core/widgets/app_top_bar.dart';
import 'package:skoolzstar/core/widgets/avatar_circle.dart';
import 'package:skoolzstar/core/widgets/loading_view.dart';
import 'package:skoolzstar/data/models/missing_feedback.dart';
import 'package:skoolzstar/data/repositories/missing_feedback_repository.dart';
import 'package:skoolzstar/features/missing_feedback/cubit/missing_feedback_cubit.dart';
import 'package:skoolzstar/features/missing_feedback/widgets/missing_feedback_sheet.dart';

/// Students who still have no feedback from the teacher after an ended
/// session, grouped by session. Tapping one opens the composer.
class MissingFeedbackScreen extends StatelessWidget {
  const MissingFeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          MissingFeedbackCubit(context.read<MissingFeedbackRepository>())
            ..load(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  Future<void> _compose(BuildContext context, MissingFeedback item) async {
    context.dismissKeyboard();
    final cubit = context.read<MissingFeedbackCubit>();
    final sent = await showMissingFeedbackSheet(
      context,
      item: item,
      onSend: (message, {required isPositive}) =>
          cubit.send(item, message: message, isPositive: isPositive),
    );
    if ((sent ?? false) && context.mounted) {
      _snack(context, 'Feedback sent to parent');
    }
  }

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MissingFeedbackCubit>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Missing Feedback'),
      body: SafeArea(
        top: false,
        bottom: false,
        child: BlocBuilder<MissingFeedbackCubit, MissingFeedbackState>(
          builder: (context, state) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  children: [
                    AppSearchField(
                      hint: 'Search student or session',
                      onChanged: cubit.setSearch,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _RangeField(range: state.range, onChanged: cubit.setRange),
                  ],
                ),
              ),
              Expanded(
                child: switch (state.status) {
                  MissingFeedbackStatus.loading => const LoadingView(),
                  MissingFeedbackStatus.error => ErrorView(
                    message: state.error,
                    onRetry: cubit.load,
                  ),
                  MissingFeedbackStatus.loaded => RefreshIndicator(
                    color: context.brand.primary,
                    onRefresh: () async {
                      final error = await cubit.refresh();
                      if (error != null && context.mounted) {
                        _snack(context, error);
                      }
                    },
                    child: _List(
                      state: state,
                      onTap: (item) => _compose(context, item),
                    ),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangeField extends StatelessWidget {
  const _RangeField({required this.range, required this.onChanged});

  final DayRange range;
  final ValueChanged<DayRange> onChanged;

  Future<void> _pick(BuildContext context) async {
    context.dismissKeyboard();
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(start: range.from, end: range.to),
    );
    if (picked != null) onChanged((from: picked.start, to: picked.end));
  }

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('d MMM y');
    return AppCard(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(
            Icons.calendar_today_rounded,
            size: 18,
            color: context.brand.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '${format.format(range.from)} – ${format.format(range.to)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium,
            ),
          ),
          const Icon(
            Icons.expand_more_rounded,
            size: 20,
            color: AppColors.iconSubtle,
          ),
        ],
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.state, required this.onTap});

  final MissingFeedbackState state;
  final ValueChanged<MissingFeedback> onTap;

  @override
  Widget build(BuildContext context) {
    final sessions = <String, List<MissingFeedback>>{};
    for (final item in state.items) {
      sessions.putIfAbsent(item.sessionKey, () => []).add(item);
    }
    final groups = sessions.values.toList();
    final padding = EdgeInsets.fromLTRB(
      AppSpacing.lg,
      0,
      AppSpacing.lg,
      AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
    );

    if (groups.isEmpty && !state.hasMore) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        children: [
          if (state.search.isEmpty)
            const AppEmptyState(
              icon: Icons.task_alt_rounded,
              title: 'All caught up',
              subtitle: 'Every student has feedback for these dates.',
            )
          else
            const AppEmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matches',
              subtitle: 'Try another name or change the dates.',
            ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: padding,
      itemCount: groups.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              '${state.total} ${state.total == 1 ? 'student' : 'students'} '
              'without feedback',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          );
        }
        if (i == groups.length + 1) return _Footer(state: state);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _SessionGroup(items: groups[i - 1], onTap: onTap),
        );
      },
    );
  }
}

class _SessionGroup extends StatelessWidget {
  const _SessionGroup({required this.items, required this.onTap});

  final List<MissingFeedback> items;
  final ValueChanged<MissingFeedback> onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              missingFeedbackSessionLine(items.first),
              style: AppTextStyles.labelLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in items)
            _StudentRow(
              key: ValueKey(item.key),
              item: item,
              onTap: () => onTap(item),
            ),
        ],
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.item, required this.onTap, super.key});

  final MissingFeedback item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              AvatarCircle(
                imageUrl: item.studentPhotoUrl,
                name: item.studentName,
                size: 40,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.studentName, style: AppTextStyles.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      item.passedLabel,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.rate_review_outlined,
                size: 22,
                color: context.brand.primary,
                semanticLabel: 'Send feedback',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fetches the next page as soon as the end of the list is built.
class _Footer extends StatelessWidget {
  const _Footer({required this.state});

  final MissingFeedbackState state;

  @override
  Widget build(BuildContext context) {
    if (!state.hasMore) return const SizedBox.shrink();
    final cubit = context.read<MissingFeedbackCubit>();
    if (state.loadMoreFailed) {
      return Center(
        child: TextButton(
          onPressed: cubit.loadMore,
          child: const Text('Could not load more. Retry'),
        ),
      );
    }
    if (!state.loadingMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!cubit.isClosed) cubit.loadMore();
      });
    }
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.md),
      child: LoadingView(),
    );
  }
}
