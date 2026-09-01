package com.sprout.budget.application.insights;

import java.time.YearMonth;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Builds monthly chart buckets from a resolved insights period (not rolling from "today").
 */
public final class InsightsChartMonths {

    private InsightsChartMonths() {
    }

    public static List<YearMonth> lastMonthsWithinPeriod(InsightsPeriod period, int maxMonths) {
        YearMonth endMonth = YearMonth.from(period.toExclusive().minusDays(1));
        YearMonth startMonth = YearMonth.from(period.from());

        List<YearMonth> months = new ArrayList<>();
        YearMonth cursor = endMonth;
        while (!cursor.isBefore(startMonth) && months.size() < maxMonths) {
            months.add(cursor);
            cursor = cursor.minusMonths(1);
        }
        Collections.reverse(months);
        return months;
    }

    public static int chartMaxMonths(InsightsPeriod period) {
        return switch (period.preset()) {
            case TRAILING_12_MONTHS -> 12;
            case THIS_MONTH -> 6;
            case ALL_TIME -> 24;
            case TRAILING_30_DAYS -> 6;
            case CUSTOM -> 12;
        };
    }
}
