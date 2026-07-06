package com.sprout.budget.adapters.api.dto;

import jakarta.validation.constraints.NotBlank;

public record UpdateTransactionCategoryRequest(
        @NotBlank String categoryId
) {}
