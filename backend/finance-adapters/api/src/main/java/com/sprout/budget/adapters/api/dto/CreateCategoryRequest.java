package com.sprout.budget.adapters.api.dto;

import jakarta.validation.constraints.NotBlank;

public record CreateCategoryRequest(
        @NotBlank String name,
        String slug,
        String icon,
        String color,
        int sortOrder
) {}
