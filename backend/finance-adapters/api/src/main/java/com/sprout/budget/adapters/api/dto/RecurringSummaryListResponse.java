package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.RecurringListItem;
import com.sprout.budget.application.result.RecurringSummaryResult;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

public record RecurringSummaryListResponse(
        String month,
        LocalDate periodStart,
        LocalDate periodEnd,
        BigDecimal monthlyRecurringIn,
        BigDecimal monthlyRecurringOut,
        List<RecurringResponse> items
) {
    public static RecurringSummaryListResponse from(RecurringSummaryResult result) {
        return new RecurringSummaryListResponse(
                result.month().toString(),
                result.periodStart(),
                result.periodEnd(),
                result.monthlyRecurringIn(),
                result.monthlyRecurringOut(),
                result.items().stream()
                        .map(RecurringSummaryListResponse::toResponse)
                        .toList()
        );
    }

    private static RecurringResponse toResponse(RecurringListItem item) {
        return RecurringResponse.from(
                item.recurring(),
                item.categoryName(),
                item.categorySlug()
        );
    }
}
