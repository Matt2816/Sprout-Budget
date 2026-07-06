package com.sprout.budget.application.command;

public record UpdateCategoryCommand(
        String name,
        String slug,
        String icon,
        String color,
        Integer sortOrder
) {}
