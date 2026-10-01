package com.sprout.budget.adapters.api.dto;

import jakarta.validation.constraints.NotNull;

public record SetRecurringActiveRequest(
        @NotNull Boolean active
) {}
