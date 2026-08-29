package com.sprout.budget.application.result;

import com.sprout.budget.domain.recurring.RecurringTransaction;

public record RecurringListItem(
        RecurringTransaction recurring,
        String categoryName,
        String categorySlug
) {}
