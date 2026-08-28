import 'package:intl/intl.dart';

/// Shared date formatting and parsing for Sprout form fields and API payloads.
abstract final class SproutDates {
  static final _formDisplay = DateFormat('MMMM d, yyyy');
  static final _shortDisplay = DateFormat('MMM d');
  static final _iso = DateFormat('yyyy-MM-dd');

  static String formatFormDate(DateTime date) => _formDisplay.format(date);

  static String formatShortDate(DateTime date) => _shortDisplay.format(date);

  static String formatRecurringNextLabel(DateTime date) =>
      'Next: ${_shortDisplay.format(date)}';

  static String toIsoDate(DateTime date) => _iso.format(date);

  /// Parses form display text, ISO dates, or short labels like `Jul 1`.
  static DateTime? parseFlexible(String text, {DateTime? reference}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    final full = _formDisplay.tryParse(trimmed);
    if (full != null) return full;

    final iso = _iso.tryParse(trimmed);
    if (iso != null) return iso;

    final short = _shortDisplay.tryParse(trimmed);
    if (short != null) {
      final anchor = reference ?? DateTime.now();
      return DateTime(anchor.year, short.month, short.day);
    }

    return null;
  }

  /// Parses a recurring list label such as `Next: Jul 1` or `Paused`.
  static DateTime? parseRecurringNextLabel(String nextLabel, {DateTime? fallback}) {
    if (nextLabel == 'Paused') {
      return fallback;
    }
    final stripped = nextLabel.replaceFirst(RegExp(r'^Next:\s*'), '');
    return parseFlexible(stripped, reference: fallback) ?? fallback;
  }
}
