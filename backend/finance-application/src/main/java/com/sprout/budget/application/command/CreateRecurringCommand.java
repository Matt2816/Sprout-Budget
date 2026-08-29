package com.sprout.budget.application.command;

import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringType;

import java.math.BigDecimal;
import java.time.LocalDate;

public record CreateRecurringCommand(
        RecurringType type,
        String name,
        BigDecimal amount,
        String currency,
        RecurringFrequency frequency,
        LocalDate nextDate,
        String categoryId,
        boolean active
) {}
