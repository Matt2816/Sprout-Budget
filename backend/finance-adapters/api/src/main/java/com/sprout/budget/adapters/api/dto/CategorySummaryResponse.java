package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.CategorySummaryItem;
import com.sprout.budget.domain.category.Category;

import java.math.BigDecimal;

public record CategorySummaryResponse(
        String id,
        String slug,
        String name,
        String icon,
        String color,
        int sortOrder,
        boolean system,
        BigDecimal monthlyBudget,
        BigDecimal spentThisMonth,
        BigDecimal remaining,
        BigDecimal overAmount,
        String budgetStatus
) {
    public static CategorySummaryResponse from(CategorySummaryItem item) {
        Category category = item.category();
        return new CategorySummaryResponse(
                category.id().value().toString(),
                category.slug(),
                category.name(),
                category.icon(),
                category.color(),
                category.sortOrder(),
                category.system(),
                category.monthlyBudget(),
                item.spentThisMonth(),
                item.remaining(),
                item.overAmount(),
                item.budgetStatus().apiValue()
        );
    }
}
