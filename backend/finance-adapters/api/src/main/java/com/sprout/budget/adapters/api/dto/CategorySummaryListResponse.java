package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.CategorySummaryResult;

import java.time.LocalDate;
import java.util.List;

public record CategorySummaryListResponse(
        String month,
        LocalDate periodStart,
        LocalDate periodEnd,
        List<CategorySummaryResponse> categories
) {
    public static CategorySummaryListResponse from(CategorySummaryResult result) {
        return new CategorySummaryListResponse(
                result.month().toString(),
                result.periodStart(),
                result.periodEnd(),
                result.categories().stream().map(CategorySummaryResponse::from).toList()
        );
    }
}
