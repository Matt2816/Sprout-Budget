package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.TransactionSource;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.UUID;

public record UpdateTransactionRequest(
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
        String categoryId,
        Boolean recategorize
) {}
