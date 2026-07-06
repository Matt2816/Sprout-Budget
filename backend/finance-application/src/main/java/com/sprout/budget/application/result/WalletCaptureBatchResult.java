package com.sprout.budget.application.result;

import java.util.List;

public record WalletCaptureBatchResult(
        int total,
        int created,
        int duplicates,
        int skipped,
        List<WalletCaptureBatchItemResult> items
) {}
