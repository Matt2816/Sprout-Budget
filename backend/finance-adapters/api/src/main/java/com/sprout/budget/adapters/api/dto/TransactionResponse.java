package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.transaction.Transaction;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

public record TransactionResponse(
        String id,
        BigDecimal amount,
        String currency,
        String description,
        String rawMerchant,
        String normalizedMerchant,
        LocalDate transactionDate,
        String source,
        String confidenceLevel,
        String categoryId,
        boolean needsCategoryRule,
        String externalId,
        String location,
        String cardType,
        Instant createdAt
) {
    public static TransactionResponse from(Transaction transaction) {
        String categoryId = transaction.categoryId().map(id -> id.value().toString()).orElse(null);
        return new TransactionResponse(
                transaction.id().value().toString(),
                transaction.amount().amount(),
                transaction.amount().currency().getCurrencyCode(),
                transaction.description().orElse(null),
                transaction.merchant().raw(),
                transaction.merchant().normalized(),
                transaction.transactionDate(),
                transaction.source().name(),
                transaction.confidenceLevel().name(),
                categoryId,
                categoryId == null,
                transaction.externalId().orElse(null),
                transaction.location().orElse(null),
                transaction.cardType().orElse(null),
                transaction.createdAt()
        );
    }
}
