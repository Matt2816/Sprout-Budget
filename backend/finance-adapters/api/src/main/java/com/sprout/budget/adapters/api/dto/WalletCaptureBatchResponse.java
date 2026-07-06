package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.result.WalletCaptureBatchResult;

import java.util.List;

public record WalletCaptureBatchResponse(
        int total,
        int created,
        int duplicates,
        int skipped,
        List<WalletCaptureBatchItemResponse> items
) {
    public static WalletCaptureBatchResponse from(WalletCaptureBatchResult result) {
        return new WalletCaptureBatchResponse(
                result.total(),
                result.created(),
                result.duplicates(),
                result.skipped(),
                result.items().stream().map(WalletCaptureBatchItemResponse::from).toList()
        );
    }
}
