package com.sprout.budget.application.result;

public record BulkImportDuplicateItem(
        int index,
        String reason,
        String matchedTransactionId
) {}
