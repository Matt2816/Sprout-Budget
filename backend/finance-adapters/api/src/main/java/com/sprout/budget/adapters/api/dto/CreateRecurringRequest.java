package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;
import java.time.LocalDate;

public record CreateRecurringRequest(
        @NotNull RecurringType type,
        @NotBlank String name,
        @NotNull @Positive BigDecimal amount,
        String currency,
        @NotNull RecurringFrequency frequency,
        @NotNull LocalDate nextDate,
        String categoryId,
        boolean active,
        LocalDate backloadFrom
) {}
