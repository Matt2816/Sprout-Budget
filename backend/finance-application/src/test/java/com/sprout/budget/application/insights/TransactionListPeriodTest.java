package com.sprout.budget.application.insights;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.time.LocalDate;
import java.time.YearMonth;
import org.junit.jupiter.api.Test;

class TransactionListPeriodTest {

    @Test
    void forMonthUsesHalfOpenInterval() {
        TransactionListPeriod period = TransactionListPeriod.forMonth(YearMonth.of(2026, 8));

        assertEquals(LocalDate.of(2026, 8, 1), period.startInclusive());
        assertEquals(LocalDate.of(2026, 9, 1), period.endExclusive());
    }

    @Test
    void forInclusiveDatesTreatsToAsInclusive() {
        TransactionListPeriod period = TransactionListPeriod.forInclusiveDates(
                LocalDate.of(2026, 8, 1),
                LocalDate.of(2026, 8, 31)
        );

        assertEquals(LocalDate.of(2026, 8, 1), period.startInclusive());
        assertEquals(LocalDate.of(2026, 9, 1), period.endExclusive());
    }

    @Test
    void resolvePrefersMonthOverFromTo() {
        TransactionListPeriod period = TransactionListPeriod.resolve("2026-08", null, null);

        assertEquals(LocalDate.of(2026, 8, 1), period.startInclusive());
        assertEquals(LocalDate.of(2026, 9, 1), period.endExclusive());
    }

    @Test
    void resolveReturnsNullWhenNoBoundsProvided() {
        assertNull(TransactionListPeriod.resolve(null, null, null));
    }

    @Test
    void resolveRejectsMixedMonthAndFromTo() {
        assertThrows(
                IllegalArgumentException.class,
                () -> TransactionListPeriod.resolve("2026-08", "2026-08-01", "2026-08-31")
        );
    }

    @Test
    void resolveRequiresBothFromAndTo() {
        assertThrows(
                IllegalArgumentException.class,
                () -> TransactionListPeriod.resolve(null, "2026-08-01", null)
        );
    }
}
