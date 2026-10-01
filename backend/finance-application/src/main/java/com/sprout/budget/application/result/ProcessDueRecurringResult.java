package com.sprout.budget.application.result;

public record ProcessDueRecurringResult(
        int rulesProcessed,
        int occurrencesCreated,
        int occurrencesDuplicate,
        int occurrencesSkipped
) {}
