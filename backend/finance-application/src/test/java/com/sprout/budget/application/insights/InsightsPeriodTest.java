package com.sprout.budget.application.insights;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class InsightsPeriodTest {

    private static final LocalDate TODAY = LocalDate.of(2026, 8, 30);

    @Test
    void thisMonthPriorIsPreviousCalendarMonth() {
        InsightsPeriod period = InsightsPeriod.resolve(InsightsPreset.THIS_MONTH, null, null, TODAY);
        InsightsPeriod prior = period.priorPeriod();

        assertEquals(LocalDate.of(2026, 7, 1), prior.from());
        assertEquals(LocalDate.of(2026, 7, 31), prior.toInclusive());
        assertEquals("Compared to last month", period.compareLabel());
    }

    @Test
    void allTimeHasNoPrior() {
        InsightsPeriod period = InsightsPeriod.resolve(InsightsPreset.ALL_TIME, null, null, TODAY);
        assertNull(period.priorPeriod());
    }

    @Test
    void customPriorIsEqualLengthWindow() {
        InsightsPeriod period = InsightsPeriod.resolve(
                InsightsPreset.CUSTOM,
                LocalDate.of(2026, 4, 1),
                LocalDate.of(2026, 8, 17),
                TODAY
        );
        InsightsPeriod prior = period.priorPeriod();

        assertEquals(LocalDate.of(2025, 11, 13), prior.from());
        assertEquals(LocalDate.of(2026, 3, 31), prior.toInclusive());
        assertEquals("Compared to prior period", period.compareLabel());
    }
}
