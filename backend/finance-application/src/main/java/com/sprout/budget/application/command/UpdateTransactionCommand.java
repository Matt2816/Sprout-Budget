package com.sprout.budget.application.command;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.TransactionSource;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.UUID;

public record UpdateTransactionCommand(
        String merchant,
        BigDecimal amount,
        String currency,
        LocalDate transactionDate,
        TransactionSource source,
        ConfidenceLevel confidenceLevel,
        String description,
        String externalId,
        String location,
        String cardType,
        UUID accountId,
        CategoryId explicitCategoryId,
        boolean recategorize
) {
    public UpdateTransactionCommand {
        if (currency == null || currency.isBlank()) {
            currency = "USD";
        }
    }
}
