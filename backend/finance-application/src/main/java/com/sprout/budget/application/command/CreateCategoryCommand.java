package com.sprout.budget.application.command;

public record CreateCategoryCommand(
        String name,
        String slug,
        String icon,
        String color,
        int sortOrder
) {
    public CreateCategoryCommand {
        if (sortOrder <= 0) {
            sortOrder = 100;
        }
    }
}
