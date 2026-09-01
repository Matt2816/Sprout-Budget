package com.sprout.budget.domain.transaction;

import com.sprout.budget.domain.category.CategoryId;

import java.math.BigDecimal;

public record WeeklyCategorySpendAggregate(
        int isoYear,
        int isoWeek,
        CategoryId categoryId,
        BigDecimal total
) {}
