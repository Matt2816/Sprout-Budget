package com.sprout.budget.application.result;

import com.sprout.budget.domain.transaction.Transaction;

import java.util.List;

public record TransactionReviewPageResult(
        List<Transaction> transactions,
        String nextCursor,
        long totalCount
) {
}
