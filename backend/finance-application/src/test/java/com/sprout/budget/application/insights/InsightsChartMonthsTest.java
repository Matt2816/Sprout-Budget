package com.sprout.budget.application.insights;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.time.LocalDate;
import java.util.List;
import org.junit.jupiter.api.Test;

class InsightsChartMonthsTest {

    @Test
    void buildsMonthsFromResolvedPeriodEnd() {
        InsightsPeriod period = InsightsPeriod.resolve(
                InsightsPreset.CUSTOM,
                LocalDate.of(2024, 1, 15),
                LocalDate.of(2024, 3, 20),
                LocalDate.of(2024, 3, 20)
        );

        List<java.time.YearMonth> months = InsightsChartMonths.lastMonthsWithinPeriod(period, 6);

        assertEquals(
                List.of(
                        java.time.YearMonth.of(2024, 1),
                        java.time.YearMonth.of(2024, 2),
                        java.time.YearMonth.of(2024, 3)
                ),
                months
        );
    }
}
