package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.BulkImportErrorItem;

public record BulkImportErrorResponse(
        int index,
        String reason
) {
    public static BulkImportErrorResponse from(BulkImportErrorItem item) {
        return new BulkImportErrorResponse(item.index(), item.reason());
    }
}
