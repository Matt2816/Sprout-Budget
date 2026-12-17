package com.sprout.budget.application.insights;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.temporal.TemporalAdjusters;
import java.util.Locale;

public record InsightsPeriod(
        LocalDate from,
        LocalDate toInclusive,
        LocalDate toExclusive,
        InsightsPreset preset,
        String label
) {
    private static final DateTimeFormatter LABEL_FORMAT =
            DateTimeFormatter.ofPattern("MMM d, yyyy", Locale.US);

    public static InsightsPeriod resolve(
            InsightsPreset preset,
            LocalDate customFrom,
            LocalDate customToInclusive,
            LocalDate today
    ) {
        return switch (preset) {
            case THIS_MONTH -> {
                LocalDate start = today.with(TemporalAdjusters.firstDayOfMonth());
                LocalDate endExclusive = start.plusMonths(1);
                yield of(start, endExclusive.minusDays(1), endExclusive, preset);
            }
            case TRAILING_12_MONTHS -> {
                LocalDate start = today.minusMonths(11).with(TemporalAdjusters.firstDayOfMonth());
                LocalDate endExclusive = today.with(TemporalAdjusters.firstDayOfMonth()).plusMonths(1);
                yield of(start, endExclusive.minusDays(1), endExclusive, preset);
            }
            case ALL_TIME -> of(LocalDate.of(1970, 1, 1), today, today.plusDays(1), preset);
            case TRAILING_30_DAYS -> {
                LocalDate start = today.minusDays(29);
                LocalDate endExclusive = today.plusDays(1);
                yield of(start, today, endExclusive, preset);
            }
            case CUSTOM -> {
                LocalDate start = customFrom != null ? customFrom : today.with(TemporalAdjusters.firstDayOfMonth());
                LocalDate endInc = customToInclusive != null ? customToInclusive : today;
                if (start.isAfter(endInc)) {
                    throw new IllegalArgumentException("Invalid date range: from must be on or before to");
                }
                LocalDate endExclusive = endInc.plusDays(1);
                yield of(start, endInc, endExclusive, preset);
            }
        };
    }

    private static InsightsPeriod of(
            LocalDate from,
            LocalDate toInclusive,
            LocalDate toExclusive,
            InsightsPreset preset
    ) {
        String label = LABEL_FORMAT.format(from) + " – " + LABEL_FORMAT.format(toInclusive);
        return new InsightsPeriod(from, toInclusive, toExclusive, preset, label);
    }

    /**
     * Prior window for Direction C compare. {@code ALL_TIME} has no prior.
     * {@code THIS_MONTH} uses the previous calendar month; all other presets use an
     * equal-length window immediately before {@link #from()}.
     */
    public InsightsPeriod priorPeriod() {
        if (preset == InsightsPreset.ALL_TIME) {
            return null;
        }
        if (preset == InsightsPreset.THIS_MONTH) {
            LocalDate priorStart = from.minusMonths(1).with(TemporalAdjusters.firstDayOfMonth());
            LocalDate priorEndExclusive = from;
            return of(priorStart, priorEndExclusive.minusDays(1), priorEndExclusive, InsightsPreset.CUSTOM);
        }
        long days = toExclusive.toEpochDay() - from.toEpochDay();
        if (days <= 0) {
            return null;
        }
        LocalDate priorStart = from.minusDays(days);
        LocalDate priorEndExclusive = from;
        return of(priorStart, priorEndExclusive.minusDays(1), priorEndExclusive, InsightsPreset.CUSTOM);
    }

    public String compareLabel() {
        return preset == InsightsPreset.THIS_MONTH
                ? "Compared to last month"
                : "Compared to prior period";
    }
}
