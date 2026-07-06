package com.sprout.budget.application.result;

import com.sprout.budget.domain.transaction.Transaction;

public record IngestTransactionResult(
        String status,
        String message,
        Transaction transaction
) {
    public static IngestTransactionResult created(Transaction transaction) {
        return new IngestTransactionResult("created", "Transaction saved", transaction);
    }

    public static IngestTransactionResult duplicate(Transaction transaction) {
        return new IngestTransactionResult("duplicate", "Transaction already exists", transaction);
    }

    public static IngestTransactionResult skipped(String message) {
        return new IngestTransactionResult("skipped", message, null);
    }

    public static IngestTransactionResult review(Transaction transaction) {
        return new IngestTransactionResult("review", "Transaction queued for review", transaction);
    }
}
