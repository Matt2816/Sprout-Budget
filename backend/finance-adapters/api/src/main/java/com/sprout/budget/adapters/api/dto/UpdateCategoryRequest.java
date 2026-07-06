package com.sprout.budget.adapters.api.dto;

public record UpdateCategoryRequest(
        String name,
        String slug,
        String icon,
        String color,
        Integer sortOrder
) {}
