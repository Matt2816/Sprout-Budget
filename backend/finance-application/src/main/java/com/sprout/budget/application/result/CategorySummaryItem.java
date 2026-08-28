package com.sprout.budget.application.result;

import com.sprout.budget.domain.category.BudgetStatus;
import com.sprout.budget.domain.category.Category;

import java.math.BigDecimal;

public record CategorySummaryItem(
        Category category,
        BigDecimal spentThisMonth,
        BigDecimal remaining,
        BigDecimal overAmount,
        BudgetStatus budgetStatus
) {}
