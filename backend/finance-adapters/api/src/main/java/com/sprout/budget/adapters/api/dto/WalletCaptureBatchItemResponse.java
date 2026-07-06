package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.WalletCaptureBatchItemResult;

public record WalletCaptureBatchItemResponse(
        int index,
        String status,
        String message,
        String transactionId
) {
    public static WalletCaptureBatchItemResponse from(WalletCaptureBatchItemResult result) {
        return new WalletCaptureBatchItemResponse(
                result.index(),
                result.status(),
                result.message(),
                result.transactionId()
        );
    }
}
