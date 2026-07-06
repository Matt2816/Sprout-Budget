package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.TransactionSource;
import org.junit.jupiter.api.Test;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class TransactionResponseTest {

    @Test
    void needsCategoryRuleTrueWhenCategoryIdIsNull() {
        Transaction transaction = sampleTransaction(null);

        TransactionResponse response = TransactionResponse.from(transaction);

        assertTrue(response.needsCategoryRule());
    }

    @Test
    void needsCategoryRuleFalseWhenCategoryAssigned() {
        CategoryId dining = CategoryId.of(UUID.fromString("10000000-0000-0000-0000-000000000002"));
        Transaction transaction = sampleTransaction(dining);

        TransactionResponse response = TransactionResponse.from(transaction);

        assertFalse(response.needsCategoryRule());
    }

    private static Transaction sampleTransaction(CategoryId categoryId) {
        return Transaction.builder()
                .id(TransactionId.generate())
                .tenantId(TenantId.BOOTSTRAP)
                .amount(Money.usd(new BigDecimal("12.34")))
                .merchant(MerchantName.of("Unknown Shop", "UNKNOWN SHOP"))
                .transactionDate(LocalDate.of(2026, 6, 1))
                .source(TransactionSource.MANUAL)
                .confidenceLevel(ConfidenceLevel.HIGH)
                .dedupeFingerprint(new DedupeFingerprint("abc123"))
                .categoryId(categoryId)
                .createdAt(Instant.now())
                .updatedAt(Instant.now())
                .build();
    }
}
