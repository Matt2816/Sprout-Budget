package com.sprout.budget.application.command;

import java.math.BigDecimal;

public record UpdateCategoryCommand(
        String name,
        String slug,
        String icon,
        String color,
        Integer sortOrder,
        BigDecimal monthlyBudget
) {}
