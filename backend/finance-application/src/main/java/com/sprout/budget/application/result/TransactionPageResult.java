package com.sprout.budget.application.result;

import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;

import java.time.LocalDate;
import java.util.List;

public record TransactionPageResult(
        List<Transaction> transactions,
        String nextCursor
) {
    public static String encodeCursor(LocalDate date, TransactionId id) {
        return date + "|" + id.value();
    }

    public static Cursor decodeCursor(String cursor) {
        if (cursor == null || cursor.isBlank()) {
            return null;
        }
        String[] parts = cursor.split("\\|", 2);
        if (parts.length != 2) {
            throw new IllegalArgumentException("Invalid cursor format");
        }
        return new Cursor(LocalDate.parse(parts[0]), TransactionId.parse(parts[1]));
    }

    public record Cursor(LocalDate date, TransactionId id) {}
}
