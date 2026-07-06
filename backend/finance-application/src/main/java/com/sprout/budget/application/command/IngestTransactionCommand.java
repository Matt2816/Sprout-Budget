package com.sprout.budget.application.command;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.TransactionSource;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.UUID;

public record IngestTransactionCommand(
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
        CategoryId explicitCategoryId
) {
    public IngestTransactionCommand(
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
            UUID accountId
    ) {
        this(
                merchant,
                amount,
                currency,
                transactionDate,
                source,
                confidenceLevel,
                description,
                externalId,
                location,
                cardType,
                accountId,
                null
        );
    }

    public IngestTransactionCommand {
        if (currency == null || currency.isBlank()) {
            currency = "USD";
        }
        if (confidenceLevel == null) {
            confidenceLevel = ConfidenceLevel.HIGH;
        }
    }
}
