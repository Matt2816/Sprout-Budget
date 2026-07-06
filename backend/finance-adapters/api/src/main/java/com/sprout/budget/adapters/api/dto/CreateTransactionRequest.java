package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.TransactionSource;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.UUID;

public record CreateTransactionRequest(
        @NotBlank String merchant,
        @NotNull BigDecimal amount,
        String currency,
        @NotNull LocalDate transactionDate,
        TransactionSource source,
        ConfidenceLevel confidenceLevel,
        String description,
        String externalId,
        String location,
        String cardType,
        UUID accountId,
        String categoryId
) {}
