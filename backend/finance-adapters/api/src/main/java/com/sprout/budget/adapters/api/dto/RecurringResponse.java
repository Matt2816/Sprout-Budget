package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.recurring.RecurringTransaction;

import java.math.BigDecimal;
import java.time.LocalDate;

public record RecurringResponse(
        String id,
        String type,
        String name,
        BigDecimal amount,
        String currency,
        String frequency,
        LocalDate anchorDate,
        LocalDate nextDueDate,
        String categoryId,
        String categoryName,
        String categorySlug,
        boolean active
) {
    public static RecurringResponse from(RecurringTransaction recurring, String categoryName, String categorySlug) {
        return new RecurringResponse(
                recurring.id().value().toString(),
                recurring.type().name(),
                recurring.name(),
                recurring.amount(),
                recurring.currency(),
                recurring.frequency().name(),
                recurring.anchorDate(),
                recurring.nextDueDate(),
                recurring.categoryId() == null ? null : recurring.categoryId().value().toString(),
                categoryName,
                categorySlug,
                recurring.active()
        );
    }
}
