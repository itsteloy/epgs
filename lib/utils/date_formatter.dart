/// Local-date helpers. Record keys use the local calendar day (`yyyy-MM-dd`)
/// so a record never shifts a day because of UTC conversion.
abstract final class DateFormatter {
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _weekdaysShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _pad(int value) => value.toString().padLeft(2, '0');

  /// `2026-12-28`
  static String dateKey(DateTime date) =>
      '${date.year}-${_pad(date.month)}-${_pad(date.day)}';

  /// `2026-12`
  static String monthKey(DateTime date) => '${date.year}-${_pad(date.month)}';

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isToday(DateTime date) => isSameDay(date, DateTime.now());

  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// `Wednesday, Dec 28, 2026`
  static String formatFull(DateTime date) =>
      '${_weekdays[date.weekday - 1]}, ${_monthsShort[date.month - 1]} ${date.day}, ${date.year}';

  /// `Dec 28, 2026`
  static String formatShort(DateTime date) =>
      '${_monthsShort[date.month - 1]} ${date.day}, ${date.year}';

  /// `December 2026`
  static String formatMonth(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';

  static String weekdayShort(int weekday) => _weekdaysShort[weekday - 1];
}
