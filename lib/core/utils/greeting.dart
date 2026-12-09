/// Part of day used by the home greeting.
enum DayPart {
  morning('Good morning'),
  afternoon('Good afternoon'),
  evening('Good evening');

  const DayPart(this.greeting);

  final String greeting;

  /// Morning until noon, afternoon until 17:00, evening after.
  static DayPart of(DateTime time) => switch (time.hour) {
    < 12 => DayPart.morning,
    < 17 => DayPart.afternoon,
    _ => DayPart.evening,
  };
}
