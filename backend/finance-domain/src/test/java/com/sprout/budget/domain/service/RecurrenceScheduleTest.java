package com.sprout.budget.domain.service;

import com.sprout.budget.domain.recurring.RecurringFrequency;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class RecurrenceScheduleTest {

    @Test
    void weeklyAdvancesBySevenDays() {
        LocalDate anchor = LocalDate.of(2026, 1, 1);
        assertEquals(
                LocalDate.of(2026, 1, 8),
                RecurrenceSchedule.advance(anchor, RecurringFrequency.WEEKLY, anchor)
        );
    }

    @Test
    void biWeeklyAdvancesByFourteenDays() {
        LocalDate anchor = LocalDate.of(2026, 1, 1);
        assertEquals(
                LocalDate.of(2026, 1, 15),
                RecurrenceSchedule.advance(anchor, RecurringFrequency.BI_WEEKLY, anchor)
        );
    }

    @Test
    void monthlyRetainsAnchorDayWhenPossible() {
        LocalDate anchor = LocalDate.of(2026, 1, 15);
        assertEquals(
                LocalDate.of(2026, 2, 15),
                RecurrenceSchedule.advance(anchor, RecurringFrequency.MONTHLY, anchor)
        );
    }

    @Test
    void monthlyClampsEndOfMonthForAnchorDay31() {
        LocalDate anchor = LocalDate.of(2026, 1, 31);
        assertEquals(
                LocalDate.of(2026, 2, 28),
                RecurrenceSchedule.advance(anchor, RecurringFrequency.MONTHLY, anchor)
        );
        assertEquals(
                LocalDate.of(2026, 3, 31),
                RecurrenceSchedule.advance(LocalDate.of(2026, 2, 28), RecurringFrequency.MONTHLY, anchor)
        );
    }

    @Test
    void yearlyPreservesMonthAndAnchorDay() {
        LocalDate anchor = LocalDate.of(2024, 2, 29);
        assertEquals(
                LocalDate.of(2025, 2, 28),
                RecurrenceSchedule.advance(anchor, RecurringFrequency.YEARLY, anchor)
        );
    }

    @Test
    void dueDatesUpToCollectsMissedActiveOccurrences() {
        LocalDate anchor = LocalDate.of(2026, 1, 1);
        List<LocalDate> due = RecurrenceSchedule.dueDatesUpTo(
                anchor,
                RecurringFrequency.MONTHLY,
                anchor,
                LocalDate.of(2026, 3, 15)
        );
        assertEquals(List.of(
                LocalDate.of(2026, 1, 1),
                LocalDate.of(2026, 2, 1),
                LocalDate.of(2026, 3, 1)
        ), due);
    }

    @Test
    void scheduledDatesInRangeCountsWeeklyOccurrencesInMonth() {
        LocalDate anchor = LocalDate.of(2026, 7, 1);
        List<LocalDate> july = RecurrenceSchedule.scheduledDatesInRange(
                anchor,
                RecurringFrequency.WEEKLY,
                LocalDate.of(2026, 7, 1),
                LocalDate.of(2026, 8, 1)
        );
        assertEquals(5, july.size());
        assertTrue(july.stream().allMatch(date -> !date.isBefore(LocalDate.of(2026, 7, 1))));
    }

    @Test
    void scheduledDatesInRangeCountsBiWeeklyOccurrencesInMonth() {
        LocalDate anchor = LocalDate.of(2026, 7, 1);
        List<LocalDate> july = RecurrenceSchedule.scheduledDatesInRange(
                anchor,
                RecurringFrequency.BI_WEEKLY,
                LocalDate.of(2026, 7, 1),
                LocalDate.of(2026, 8, 1)
        );
        assertEquals(List.of(
                LocalDate.of(2026, 7, 1),
                LocalDate.of(2026, 7, 15),
                LocalDate.of(2026, 7, 29)
        ), july);
    }

    @Test
    void firstOccurrenceOnOrAfterWalksBackForBackload() {
        LocalDate nextDate = LocalDate.of(2026, 10, 1);
        assertEquals(
                LocalDate.of(2026, 7, 1),
                RecurrenceSchedule.firstOccurrenceOnOrAfter(
                        nextDate,
                        RecurringFrequency.MONTHLY,
                        nextDate,
                        LocalDate.of(2026, 7, 1)
                )
        );
    }

    @Test
    void firstOccurrenceOnOrAfterAdvancesWhenKnownIsBeforeStart() {
        LocalDate known = LocalDate.of(2026, 1, 1);
        assertEquals(
                LocalDate.of(2026, 4, 1),
                RecurrenceSchedule.firstOccurrenceOnOrAfter(
                        known,
                        RecurringFrequency.MONTHLY,
                        known,
                        LocalDate.of(2026, 3, 15)
                )
        );
    }

    @Test
    void retreatMonthlyPreservesAnchorDay() {
        LocalDate anchor = LocalDate.of(2026, 3, 31);
        assertEquals(
                LocalDate.of(2026, 2, 28),
                RecurrenceSchedule.retreat(LocalDate.of(2026, 3, 31), RecurringFrequency.MONTHLY, anchor)
        );
    }
}
