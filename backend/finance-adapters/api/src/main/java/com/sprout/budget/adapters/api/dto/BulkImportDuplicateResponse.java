package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.BulkImportDuplicateItem;

public record BulkImportDuplicateResponse(
        int index,
        String reason,
        String matchedTransactionId
) {
    public static BulkImportDuplicateResponse from(BulkImportDuplicateItem item) {
        return new BulkImportDuplicateResponse(item.index(), item.reason(), item.matchedTransactionId());
    }
}
