package com.sprout.budget.application.result;

public record WalletCaptureBatchItemResult(
        int index,
        String status,
        String message,
        String transactionId
) {}
