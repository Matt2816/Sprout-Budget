import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/core/utils/sprout_dates.dart';

void main() {
  test('formatFormDate renders long display label', () {
    final date = DateTime(2026, 7, 8);
    expect(SproutDates.formatFormDate(date), 'July 8, 2026');
  });

  test('formatRecurringNextLabel renders short list label', () {
    final date = DateTime(2026, 7, 1);
    expect(SproutDates.formatRecurringNextLabel(date), 'Next: Jul 1');
  });

  test('parseApiDate returns local calendar date without UTC shift', () {
    expect(
      SproutDates.parseApiDate('2026-07-08'),
      DateTime(2026, 7, 8),
    );
    expect(SproutDates.parseApiDate(''), isNull);
    expect(SproutDates.parseApiDate('07-08-2026'), isNull);
  });

  test('parseFlexible accepts form and short formats', () {
    expect(
      SproutDates.parseFlexible('July 8, 2026'),
      DateTime(2026, 7, 8),
    );
    expect(
      SproutDates.parseFlexible('2026-07-08'),
      DateTime(2026, 7, 8),
    );
    expect(
      SproutDates.parseFlexible('Jul 1', reference: DateTime(2026, 1, 1)),
      DateTime(2026, 7, 1),
    );
  });

  test('parseRecurringNextLabel strips prefix and handles paused', () {
    expect(
      SproutDates.parseRecurringNextLabel('Next: Jul 3', fallback: DateTime(2026, 1, 1)),
      DateTime(2026, 7, 3),
    );
    expect(
      SproutDates.parseRecurringNextLabel('Paused', fallback: DateTime(2026, 5, 1)),
      DateTime(2026, 5, 1),
    );
  });
}
