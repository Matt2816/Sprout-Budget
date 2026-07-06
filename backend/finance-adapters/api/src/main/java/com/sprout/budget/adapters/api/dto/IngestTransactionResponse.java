package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.IngestTransactionResult;

public record IngestTransactionResponse(
        String status,
        String message,
        TransactionResponse transaction
) {
    public static IngestTransactionResponse from(IngestTransactionResult result) {
        return new IngestTransactionResponse(
                result.status(),
                result.message(),
                result.transaction() == null ? null : TransactionResponse.from(result.transaction())
        );
    }
}
