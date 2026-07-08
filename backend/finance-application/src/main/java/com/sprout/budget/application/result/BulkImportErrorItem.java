package com.sprout.budget.application.result;

public record BulkImportErrorItem(
        int index,
        String reason
) {}
