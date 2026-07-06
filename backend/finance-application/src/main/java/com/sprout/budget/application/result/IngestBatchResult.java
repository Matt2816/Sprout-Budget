package com.sprout.budget.application.result;

public record IngestBatchResult(
        int imported,
        int skippedInvalid,
        int skippedDuplicates,
        int totalParsed
) {}
