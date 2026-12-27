import 'package:intl/intl.dart';

/// Helpers for the app's date format and for showing friendly dates.
///
/// Records are stored as "05 Mar 2025" (day, short month, year) because it is
/// easy to read and to parse without a database.
class DateHelpers {
  static const List<String> monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Converts a [DateTime] to the stored format, e.g. "05 Mar 2025".
  static String format(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')} '
      '${monthNames[date.month - 1]} ${date.year}';

  /// Parses the stored format back to a [DateTime]. Returns null if unknown.
  static DateTime? parse(dynamic raw) {
    if (raw is! String) return null;
    final parts = raw.trim().split(RegExp(r'\s+'));
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = monthNames.indexOf(parts[1]) + 1;
    final year = int.tryParse(parts[2]);
    if (day == null || month == 0 || year == null) return null;
    return DateTime(year, month, day);
  }

  /// A long, friendly date for headers, localised to [locale] if possible,
  /// e.g. "Wednesday, 14 October 2026".
  static String pretty(DateTime date, {String locale = 'en'}) {
    try {
      return DateFormat.yMMMMEEEEd(locale).format(date);
    } catch (_) {
      return DateFormat.yMMMMEEEEd('en').format(date);
    }
  }

  /// Today in the stored format.
  static String today() => format(DateTime.now());

  /// Whole days between two stored dates. Returns null if either cannot be
  /// parsed, so callers can fall back to a stored value.
  static int? daysBetween(dynamic fromRaw, dynamic toRaw) {
    final from = parse(fromRaw);
    final to = parse(toRaw);
    if (from == null || to == null) return null;
    return DateTime(to.year, to.month, to.day)
        .difference(DateTime(from.year, from.month, from.day))
        .inDays;
  }

  /// Whole days from a stored date up to today. Null if unparseable.
  static int? daysSince(dynamic raw) {
    final from = parse(raw);
    if (from == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .difference(DateTime(from.year, from.month, from.day))
        .inDays;
  }
}
