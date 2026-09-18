package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringType;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;
import java.time.LocalDate;

public record UpdateRecurringRequest(
        RecurringType type,
        String name,
        @Positive BigDecimal amount,
        String currency,
        RecurringFrequency frequency,
        LocalDate nextDate,
        String categoryId,
        Boolean active,
        LocalDate backloadFrom
) {}
