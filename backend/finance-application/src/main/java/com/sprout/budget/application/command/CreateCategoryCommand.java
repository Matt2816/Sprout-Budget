package com.sprout.budget.application.command;

import java.math.BigDecimal;

public record CreateCategoryCommand(
        String name,
        String slug,
        String icon,
        String color,
        int sortOrder,
        BigDecimal monthlyBudget
) {
    public CreateCategoryCommand {
        if (sortOrder <= 0) {
            sortOrder = 100;
        }
    }
}
