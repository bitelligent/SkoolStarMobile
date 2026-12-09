import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/data/models/session_model.dart';

/// Compact month calendar used by the Dashboard's Month view. A day with
/// sessions is tinted and carries a primary dot; today is ringed; the
/// selected day is a solid primary tile.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    required this.focus,
    required this.sessions,
    required this.selectedDate,
    required this.onPrev,
    required this.onNext,
    required this.onToday,
    required this.onDayTap,
    super.key,
  });

  final DateTime focus;
  final DateTime? selectedDate;
  final List<Session> sessions;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final ValueChanged<DateTime> onDayTap;

  List<DateTime> _daysForGrid() {
    final first = DateTime(focus.year, focus.month, 1);
    final weekdayMon0 = (first.weekday + 6) % 7;
    final start = first.subtract(Duration(days: weekdayMon0));
    return List.generate(42, (i) => start.add(Duration(days: i)));
  }

  int _countOn(DateTime d) => sessions
      .where(
        (s) =>
            s.date.year == d.year &&
            s.date.month == d.month &&
            s.date.day == d.day,
      )
      .length;

  bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final days = _daysForGrid();
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      children: [
        Row(
          children: [
            _NavCircle(icon: Icons.chevron_left_rounded, onTap: onPrev),
            Expanded(
              child: GestureDetector(
                onTap: onToday,
                child: Text(
                  DateFormat('MMMM y').format(focus),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingMedium,
                ),
              ),
            ),
            _NavCircle(icon: Icons.chevron_right_rounded, onTap: onNext),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: weekdays
              .map(
                (d) => Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: days.length,
          itemBuilder: (context, i) {
            final d = days[i];
            final inMonth = d.month == focus.month;
            final isToday = _same(d, DateTime.now());
            final isSelected = selectedDate != null && _same(d, selectedDate!);
            final count = _countOn(d);

            return _DayCell(
              day: d.day,
              inMonth: inMonth,
              isToday: isToday,
              isSelected: isSelected,
              count: count,
              onTap: () => onDayTap(d),
            );
          },
        ),
      ],
    );
  }
}

class _NavCircle extends StatelessWidget {
  const _NavCircle({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 20,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.count,
    required this.onTap,
  });

  final int day;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final hasSchedule = count > 0 && inMonth;

    // Selected → solid primary tile; a day with sessions → primary tint
    // (stronger when it is also today); today → accent ring; off-month →
    // faded. Busy days also carry a dot in the same colour.
    final Color bg;
    final Color textColor;
    if (isSelected) {
      bg = brand.primary;
      textColor = brand.onPrimary;
    } else if (hasSchedule) {
      bg = isToday ? brand.primaryLight : brand.primarySoft;
      textColor = brand.primary;
    } else {
      bg = Colors.transparent;
      textColor = inMonth ? AppColors.textPrimary : AppColors.textTertiary;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isToday && !isSelected
                ? brand.secondary
                : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$day',
              style: AppTextStyles.bodyLarge.copyWith(
                color: textColor,
                fontWeight: hasSchedule || isSelected
                    ? FontWeight.w600
                    : FontWeight.w400,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasSchedule
                    ? (isSelected ? brand.onPrimary : brand.primary)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
