package com.sprout.budget.domain.service;

import com.sprout.budget.domain.recurring.RecurringFrequency;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * Calendar-safe recurrence calculations. Monthly and yearly schedules retain the anchor day,
 * clamping to month-end when the anchor day does not exist (e.g. Jan 31 → Feb 28/29).
 */
public final class RecurrenceSchedule {

    private RecurrenceSchedule() {}

    public static LocalDate advance(LocalDate from, RecurringFrequency frequency, LocalDate anchorDate) {
        return switch (frequency) {
            case WEEKLY -> from.plusWeeks(1);
            case BI_WEEKLY -> from.plusWeeks(2);
            case MONTHLY -> addMonthsPreservingAnchorDay(from, 1, anchorDate.getDayOfMonth());
            case YEARLY -> addYearsPreservingAnchor(from, 1, anchorDate);
        };
    }

    public static LocalDate retreat(LocalDate from, RecurringFrequency frequency, LocalDate anchorDate) {
        return switch (frequency) {
            case WEEKLY -> from.minusWeeks(1);
            case BI_WEEKLY -> from.minusWeeks(2);
            case MONTHLY -> addMonthsPreservingAnchorDay(from, -1, anchorDate.getDayOfMonth());
            case YEARLY -> addYearsPreservingAnchor(from, -1, anchorDate);
        };
    }

    public static LocalDate firstOnOrAfter(
            LocalDate anchorDate,
            RecurringFrequency frequency,
            LocalDate targetDate
    ) {
        if (!targetDate.isAfter(anchorDate)) {
            return anchorDate;
        }
        LocalDate cursor = anchorDate;
        while (cursor.isBefore(targetDate)) {
            LocalDate next = advance(cursor, frequency, anchorDate);
            if (!next.isAfter(cursor)) {
                throw new IllegalStateException("Recurrence schedule did not advance");
            }
            cursor = next;
        }
        return cursor;
    }

    /**
     * Earliest occurrence on the schedule that is on or after {@code rangeStartInclusive},
     * walking backward from a known future occurrence when needed (e.g. backload from a past date).
     */
    public static LocalDate firstOccurrenceOnOrAfter(
            LocalDate knownOccurrence,
            RecurringFrequency frequency,
            LocalDate anchorDate,
            LocalDate rangeStartInclusive
    ) {
        if (knownOccurrence.isBefore(rangeStartInclusive)) {
            LocalDate cursor = knownOccurrence;
            while (cursor.isBefore(rangeStartInclusive)) {
                LocalDate next = advance(cursor, frequency, anchorDate);
                if (!next.isAfter(cursor)) {
                    throw new IllegalStateException("Recurrence schedule did not advance");
                }
                cursor = next;
            }
            return cursor;
        }

        LocalDate cursor = knownOccurrence;
        int guard = 0;
        while (guard++ < 600) {
            LocalDate previous = retreat(cursor, frequency, anchorDate);
            if (previous.isBefore(rangeStartInclusive)) {
                return cursor;
            }
            if (!previous.isBefore(cursor)) {
                throw new IllegalStateException("Recurrence schedule did not retreat");
            }
            cursor = previous;
        }
        throw new IllegalStateException("Recurrence walk-back exceeded limit");
    }

    public static List<LocalDate> dueDatesUpTo(
            LocalDate nextDueDate,
            RecurringFrequency frequency,
            LocalDate anchorDate,
            LocalDate asOfDate
    ) {
        List<LocalDate> dates = new ArrayList<>();
        LocalDate cursor = nextDueDate;
        while (!cursor.isAfter(asOfDate)) {
            dates.add(cursor);
            cursor = advance(cursor, frequency, anchorDate);
        }
        return dates;
    }

    public static List<LocalDate> scheduledDatesInRange(
            LocalDate anchorDate,
            RecurringFrequency frequency,
            LocalDate rangeStartInclusive,
            LocalDate rangeEndExclusive
    ) {
        List<LocalDate> dates = new ArrayList<>();
        if (!rangeEndExclusive.isAfter(rangeStartInclusive)) {
            return dates;
        }

        LocalDate cursor = anchorDate;
        if (cursor.isBefore(rangeStartInclusive)) {
            cursor = firstOnOrAfter(anchorDate, frequency, rangeStartInclusive);
        }

        while (cursor.isBefore(rangeEndExclusive)) {
            if (!cursor.isBefore(rangeStartInclusive)) {
                dates.add(cursor);
            }
            cursor = advance(cursor, frequency, anchorDate);
        }
        return dates;
    }

    private static LocalDate addMonthsPreservingAnchorDay(LocalDate date, int months, int anchorDay) {
        LocalDate shifted = date.plusMonths(months);
        int day = Math.min(anchorDay, shifted.lengthOfMonth());
        return shifted.withDayOfMonth(day);
    }

    private static LocalDate addYearsPreservingAnchor(LocalDate date, int years, LocalDate anchorDate) {
        LocalDate shifted = date.plusYears(years);
        int anchorDay = anchorDate.getDayOfMonth();
        int anchorMonth = anchorDate.getMonthValue();
        int day = Math.min(anchorDay, shifted.withMonth(anchorMonth).lengthOfMonth());
        return LocalDate.of(shifted.getYear(), anchorMonth, day);
    }
}
