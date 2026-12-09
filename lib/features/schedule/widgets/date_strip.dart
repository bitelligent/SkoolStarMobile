import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/brand_marks.dart';

/// Horizontal strip of day cards (14 days around the anchor). The selected
/// day gets the primary gradient background; the rest are muted. Used at
/// the top of the Schedule screen.
class DateStrip extends StatefulWidget {
  const DateStrip({
    required this.anchor,
    required this.selected,
    required this.onSelect,
    this.span = 21,
    super.key,
  });

  final DateTime anchor;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final int span;

  @override
  State<DateStrip> createState() => _DateStripState();
}

class _DateStripState extends State<DateStrip> {
  late final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected();
    });
  }

  void _scrollToSelected() {
    if (!_controller.hasClients) return;
    final list = _days();
    final target = widget.selected ?? widget.anchor;
    final i = list.indexWhere((d) => _same(d, target));
    if (i < 0) return;
    final offset = (i * 64.0 - 120).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    _controller.jumpTo(offset);
  }

  @override
  void didUpdateWidget(covariant DateStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<DateTime> _days() {
    final start = DateTime(
      widget.anchor.year,
      widget.anchor.month,
      widget.anchor.day,
    ).subtract(const Duration(days: 7));
    return List.generate(widget.span, (i) => start.add(Duration(days: i)));
  }

  bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final days = _days();
    final today = DateTime.now();
    return SizedBox(
      height: 82,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final d = days[i];
          final isSelected =
              widget.selected != null && _same(d, widget.selected!);
          final isToday = _same(d, today);
          return _DayPill(
            date: d,
            isSelected: isSelected,
            isToday: isToday,
            onTap: () => widget.onSelect(d),
          );
        },
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? brand.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: isSelected
                ? brand.primary
                : (isToday ? brand.secondary : AppColors.border),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              DateFormat('EEE').format(date).toUpperCase(),
              style: AppTextStyles.eyebrow.copyWith(
                color: isSelected
                    ? brand.onPrimaryAccent
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              style: AppTextStyles.statSmall.copyWith(
                color: isSelected ? brand.onPrimary : AppColors.textPrimary,
              ),
            ),
            // Today keeps its marker whether or not it is selected.
            if (isToday) ...[
              const SizedBox(height: 4),
              BrandStar(
                size: 7,
                color: isSelected ? brand.onPrimaryAccent : brand.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
