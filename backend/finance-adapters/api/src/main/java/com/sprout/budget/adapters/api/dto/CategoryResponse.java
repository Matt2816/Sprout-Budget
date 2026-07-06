package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.category.Category;

public record CategoryResponse(
        String id,
        String slug,
        String name,
        String icon,
        String color,
        int sortOrder,
        boolean system
) {
    public static CategoryResponse from(Category category) {
        return new CategoryResponse(
                category.id().value().toString(),
                category.slug(),
                category.name(),
                category.icon(),
                category.color(),
                category.sortOrder(),
                category.system()
        );
    }
}
