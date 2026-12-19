/// Display formatting for dates and times. Kept dependency-free (no intl):
/// the app needs only a few fixed English formats.
abstract final class DateFormatter {
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// `10:42` (24-hour).
  static String time(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

  /// `19 Dec 2026`.
  static String date(DateTime t) =>
      '${t.day} ${_months[t.month - 1]} ${t.year}';

  /// `19 Dec 2026, 10:42:05`.
  static String dateTime(DateTime t) =>
      '${date(t)}, ${time(t)}:${_two(t.second)}';

  /// Group header for lists: `TODAY`, `YESTERDAY` or `18 DEC 2026`.
  static String dayHeader(DateTime t, {required DateTime now}) {
    final day = DateTime(t.year, t.month, t.day);
    final today = DateTime(now.year, now.month, now.day);
    final difference = today.difference(day).inDays;
    if (difference == 0) return 'TODAY';
    if (difference == 1) return 'YESTERDAY';
    return date(t).toUpperCase();
  }
}
