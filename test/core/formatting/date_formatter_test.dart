import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/formatting/date_formatter.dart';

void main() {
  final now = DateTime(2026, 12, 19, 0, 5);

  test('formats time, date and date-time', () {
    final t = DateTime(2026, 1, 3, 9, 7, 5);
    expect(DateFormatter.time(t), '09:07');
    expect(DateFormatter.date(t), '3 Jan 2026');
    expect(DateFormatter.dateTime(t), '3 Jan 2026, 09:07:05');
  });

  test('day headers use calendar days, not 24-hour windows', () {
    expect(DateFormatter.dayHeader(DateTime(2026, 12, 19), now: now), 'TODAY');
    expect(
      DateFormatter.dayHeader(DateTime(2026, 12, 18, 23, 59), now: now),
      'YESTERDAY',
    );
    expect(
      DateFormatter.dayHeader(DateTime(2026, 12, 17, 23, 59), now: now),
      '17 DEC 2026',
    );
  });
}
