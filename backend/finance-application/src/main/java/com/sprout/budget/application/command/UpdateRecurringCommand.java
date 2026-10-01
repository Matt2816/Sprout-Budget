package com.sprout.budget.application.command;

import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringType;

import java.math.BigDecimal;
import java.time.LocalDate;

public record UpdateRecurringCommand(
        RecurringType type,
        String name,
        BigDecimal amount,
        String currency,
        RecurringFrequency frequency,
        LocalDate nextDate,
        String categoryId,
        Boolean active,
        LocalDate backloadFrom
) {
    public UpdateRecurringCommand(
            RecurringType type,
            String name,
            BigDecimal amount,
            String currency,
            RecurringFrequency frequency,
            LocalDate nextDate,
            String categoryId,
            Boolean active
    ) {
        this(type, name, amount, currency, frequency, nextDate, categoryId, active, null);
    }
}
