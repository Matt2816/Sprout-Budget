package com.sprout.budget.adapters.api.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;

public record CreateCategoryRequest(
        @NotBlank String name,
        String slug,
        String icon,
        String color,
        int sortOrder,
        @PositiveOrZero BigDecimal monthlyBudget
) {}
