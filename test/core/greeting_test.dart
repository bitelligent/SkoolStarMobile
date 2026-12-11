import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/utils/greeting.dart';

void main() {
  DateTime at(int h, [int m = 0]) => DateTime(2026, 12, 7, h, m);

  test('boundaries: 00:00 and 11:59 are morning', () {
    expect(DayPart.of(at(0)), DayPart.morning);
    expect(DayPart.of(at(11, 59)), DayPart.morning);
  });

  test('12:00 to 16:59 is afternoon', () {
    expect(DayPart.of(at(12)), DayPart.afternoon);
    expect(DayPart.of(at(16, 59)), DayPart.afternoon);
  });

  test('17:00 to 23:59 is evening', () {
    expect(DayPart.of(at(17)), DayPart.evening);
    expect(DayPart.of(at(23, 59)), DayPart.evening);
  });

  test('greeting text', () {
    expect(DayPart.afternoon.greeting, 'Good afternoon');
  });
}
