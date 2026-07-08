package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.BulkImportResult;
import java.util.List;

public record BulkImportResponse(
        String status,
        int insertedCount,
        int skippedDuplicateCount,
        List<BulkImportDuplicateResponse> skippedDuplicates,
        List<BulkImportErrorResponse> errors
) {
    public static BulkImportResponse from(BulkImportResult result) {
        return new BulkImportResponse(
                result.status(),
                result.insertedCount(),
                result.skippedDuplicateCount(),
                result.skippedDuplicates().stream().map(BulkImportDuplicateResponse::from).toList(),
                result.errors().stream().map(BulkImportErrorResponse::from).toList()
        );
    }
}
