package com.sprout.budget.application.result;

import java.util.List;

public record BulkImportResult(
        String status,
        int insertedCount,
        int skippedDuplicateCount,
        List<BulkImportDuplicateItem> skippedDuplicates,
        List<BulkImportErrorItem> errors
) {
    public static BulkImportResult success(
            int insertedCount,
            int skippedDuplicateCount,
            List<BulkImportDuplicateItem> skippedDuplicates
    ) {
        return new BulkImportResult("success", insertedCount, skippedDuplicateCount, skippedDuplicates, List.of());
    }

    public static BulkImportResult error(List<BulkImportErrorItem> errors) {
        return new BulkImportResult("error", 0, 0, List.of(), errors);
    }
}
