package com.sprout.budget.adapters.api.dto;

import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;

public record UpdateCategoryRequest(
        String name,
        String slug,
        String icon,
        String color,
        Integer sortOrder,
        @PositiveOrZero BigDecimal monthlyBudget
) {}
