package com.sprout.budget.application.insights;

import java.time.LocalDate;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;

/**
 * Half-open date range for listing transactions: {@code [startInclusive, endExclusive)}.
 */
public record TransactionListPeriod(LocalDate startInclusive, LocalDate endExclusive) {

    public TransactionListPeriod {
        if (startInclusive == null || endExclusive == null) {
            throw new IllegalArgumentException("Period bounds are required");
        }
        if (!startInclusive.isBefore(endExclusive)) {
            throw new IllegalArgumentException("from must be before to");
        }
    }

    public static TransactionListPeriod forMonth(YearMonth month) {
        return new TransactionListPeriod(
                month.atDay(1),
                month.plusMonths(1).atDay(1)
        );
    }

    public static TransactionListPeriod forInclusiveDates(LocalDate from, LocalDate to) {
        if (from == null || to == null) {
            throw new IllegalArgumentException("from and to are required together");
        }
        if (from.isAfter(to)) {
            throw new IllegalArgumentException("from must be on or before to");
        }
        return new TransactionListPeriod(from, to.plusDays(1));
    }

    public static TransactionListPeriod resolve(String month, String from, String to) {
        boolean hasMonth = month != null && !month.isBlank();
        boolean hasFrom = from != null && !from.isBlank();
        boolean hasTo = to != null && !to.isBlank();

        if (hasMonth) {
            if (hasFrom || hasTo) {
                throw new IllegalArgumentException("Use either month or from/to, not both");
            }
            try {
                return forMonth(YearMonth.parse(month));
            } catch (DateTimeParseException ex) {
                throw new IllegalArgumentException("Invalid month: " + month);
            }
        }

        if (hasFrom || hasTo) {
            if (!hasFrom || !hasTo) {
                throw new IllegalArgumentException("from and to are required together");
            }
            try {
                return forInclusiveDates(LocalDate.parse(from), LocalDate.parse(to));
            } catch (DateTimeParseException ex) {
                throw new IllegalArgumentException("Invalid date range");
            }
        }

        return null;
    }
}
