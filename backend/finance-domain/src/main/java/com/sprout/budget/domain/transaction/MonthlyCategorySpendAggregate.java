package com.sprout.budget.domain.transaction;

import com.sprout.budget.domain.category.CategoryId;

import java.math.BigDecimal;

public record MonthlyCategorySpendAggregate(
        int year,
        int month,
        CategoryId categoryId,
        BigDecimal total
) {}
