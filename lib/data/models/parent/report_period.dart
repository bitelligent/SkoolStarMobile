import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// Whole days from [start] to [end], both included (date only).
@immutable
class ReportRange {
  factory ReportRange(DateTime start, DateTime end) {
    final s = _day(start);
    final e = _day(end);
    return e.isBefore(s) ? ReportRange._(e, s) : ReportRange._(s, e);
  }

  const ReportRange._(this.start, this.end);

  final DateTime start;
  final DateTime end;

  /// `yyyy-MM-dd`, the format the report API takes.
  static final DateFormat _api = DateFormat('yyyy-MM-dd');

  String get apiStart => _api.format(start);
  String get apiEnd => _api.format(end);

  /// "Nov 16 – Nov 22, 2026"; the year is shown once when both ends share it.
  String get label {
    if (start == end) return DateFormat('MMM d, y').format(end);
    final from = DateFormat(start.year == end.year ? 'MMM d' : 'MMM d, y');
    return '${from.format(start)} – ${DateFormat('MMM d, y').format(end)}';
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  bool operator ==(Object other) =>
      other is ReportRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'ReportRange($start..$end)';
}

/// The ready-made periods a parent can build a subject report for.
enum ReportPeriod {
  weekly('Weekly', 'This week', 'Weekly'),
  monthly('Monthly', 'This month', 'Monthly'),
  sixMonths('6 Months', 'Last 6 months', 'SixMonths'),
  yearly('Yearly', 'Last 12 months', 'Yearly')
  ;

  const ReportPeriod(this.label, this.hint, this.apiValue);

  final String label;

  /// Plain-words description shown under [label].
  final String hint;

  /// Value of the API's `period` field.
  final String apiValue;

  /// The dates this period covers on [today]: the current week (Mon–Sun) or
  /// calendar month, or a rolling 6 / 12 months ending today.
  ReportRange rangeOn(DateTime today) {
    final d = DateTime(today.year, today.month, today.day);
    return switch (this) {
      weekly => ReportRange(
        DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday)),
        DateTime(d.year, d.month, d.day + (DateTime.sunday - d.weekday)),
      ),
      monthly => ReportRange(
        DateTime(d.year, d.month),
        DateTime(d.year, d.month + 1, 0),
      ),
      sixMonths => ReportRange(_monthsBack(d, 6), d),
      yearly => ReportRange(_monthsBack(d, 12), d),
    };
  }

  /// [months] before [d] plus one day, so the range holds exactly that many
  /// months; the day is clamped for short months (Aug 31 → Feb 28/29).
  static DateTime _monthsBack(DateTime d, int months) {
    final first = DateTime(d.year, d.month - months);
    final last = DateTime(first.year, first.month + 1, 0).day;
    final day = d.day > last ? last : d.day;
    return DateTime(first.year, first.month, day + 1);
  }
}
