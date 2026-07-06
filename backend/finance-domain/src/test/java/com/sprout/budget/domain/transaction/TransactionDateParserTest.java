package com.sprout.budget.domain.transaction;

import org.junit.jupiter.api.Test;

import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class TransactionDateParserTest {

    @Test
    void parsesWalletDateWithTimezone() {
        LocalDate date = TransactionDateParser.parseOccurredOn(
                "January 15, 2026 at 3:45:12 PM EST"
        );
        assertEquals(LocalDate.of(2026, 1, 15), date);
    }

    @Test
    void parsesExcelDateFormats() {
        assertEquals(LocalDate.of(2026, 1, 5), TransactionDateParser.parseOccurredOn("5 Jan 2026"));
        assertEquals(LocalDate.of(2026, 1, 5), TransactionDateParser.parseOccurredOn("5 Jan. 2026"));
    }

    @Test
    void rejectsInvalidAmount() {
        assertNull(TransactionDateParser.normalizeAmountString("not-a-number"));
    }
}
