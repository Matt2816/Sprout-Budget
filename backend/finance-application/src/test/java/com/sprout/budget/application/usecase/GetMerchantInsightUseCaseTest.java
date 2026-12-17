package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantSpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyCategorySpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyTotalAggregate;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class GetMerchantInsightUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final String MERCHANT = "starbucks";
    private static final LocalDate TODAY = LocalDate.of(2026, 8, 30);

    private static final ClockPort FIXED_CLOCK = new ClockPort() {
        @Override
        public LocalDate today() {
            return TODAY;
        }

        @Override
        public Instant now() {
            return TODAY.atStartOfDay(java.time.ZoneOffset.UTC).toInstant();
        }
    };

    @Test
    void returnsMerchantInsightWhenTransactionsExist() {
        MerchantTransactionRepository repository = new MerchantTransactionRepository();
        GetMerchantInsightUseCase useCase = new GetMerchantInsightUseCase(
                () -> TENANT,
                repository,
                FIXED_CLOCK
        );

        var result = useCase.execute(MERCHANT, InsightsPreset.THIS_MONTH, null, null, null, 50);

        assertTrue(result.isPresent());
        assertEquals(MERCHANT, result.get().merchant());
        assertEquals(new BigDecimal("42.00"), result.get().totalSpent());
        assertEquals(2, result.get().transactionCount());
        assertEquals(1, result.get().monthlyTotals().size());
        assertEquals("2026-08", result.get().monthlyTotals().getFirst().month());
        assertEquals(new BigDecimal("42.00"), result.get().monthlyTotals().getFirst().amount());
    }

    @Test
    void returnsZeroInsightWhenMerchantHasNoTransactionsInPeriod() {
        GetMerchantInsightUseCase useCase = new GetMerchantInsightUseCase(
                () -> TENANT,
                new MerchantTransactionRepository(),
                FIXED_CLOCK
        );

        var result = useCase.execute("unknown", InsightsPreset.THIS_MONTH, null, null, null, 50);

        assertTrue(result.isPresent());
        assertEquals("unknown", result.get().merchant());
        assertEquals(BigDecimal.ZERO, result.get().totalSpent());
        assertEquals(0, result.get().transactionCount());
        assertTrue(result.get().transactions().isEmpty());
    }

    private static final class MerchantTransactionRepository implements TransactionRepository {
        @Override
        public Transaction save(Transaction transaction) {
            return transaction;
        }

        @Override
        public Optional<Transaction> findById(TenantId tenantId, TransactionId id) {
            return Optional.empty();
        }

        @Override
        public Optional<Transaction> findByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
            return Optional.empty();
        }

        @Override
        public Optional<Transaction> findByWalletLegacyFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
            return Optional.empty();
        }

        @Override
        public List<Transaction> findPage(
                TenantId tenantId, LocalDate cursorDate, TransactionId cursorId, int limit) {
            return List.of();
        }

        @Override
        public List<Transaction> findPageInPeriod(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive,
                LocalDate cursorDate, TransactionId cursorId, int limit) {
            return List.of();
        }

        @Override
        public List<Transaction> findPageFilteredByMerchant(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, String normalizedMerchant,
                LocalDate cursorDate, TransactionId cursorId, int limit) {
            if (!MERCHANT.equals(normalizedMerchant)) {
                return List.of();
            }
            return List.of();
        }

        @Override
        public List<Transaction> findNeedsReviewPage(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive,
                LocalDate cursorDate, TransactionId cursorId, int limit) {
            return List.of();
        }

        @Override
        public long countNeedsReview(TenantId tenantId) {
            return 0;
        }

        @Override
        public long countNeedsReview(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return 0;
        }

        @Override
        public long countByTenant(TenantId tenantId) {
            return 0;
        }

        @Override
        public long countByCategory(TenantId tenantId, CategoryId categoryId) {
            return 0;
        }

        @Override
        public Map<CategoryId, BigDecimal> sumAmountByCategory(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return Map.of();
        }

        @Override
        public BigDecimal sumUncategorizedAmount(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return BigDecimal.ZERO;
        }

        @Override
        public long countInPeriod(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return 0;
        }

        @Override
        public List<MerchantSpendAggregate> sumByMerchant(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, int limit) {
            return List.of();
        }

        @Override
        public List<MerchantSpendAggregate> sumByMerchantForCategory(
                TenantId tenantId,
                CategoryId categoryId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<MonthlyCategorySpendAggregate> sumByMonthAndCategory(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumByMonthForCategory(
                TenantId tenantId, CategoryId categoryId, LocalDate startInclusive, LocalDate endExclusive) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumByMonthForUncategorized(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumExpensesByMonth(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, CategoryId incomeCategoryId) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumIncomeByMonth(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, CategoryId incomeCategoryId) {
            return List.of();
        }

        @Override
        public List<WeeklyCategorySpendAggregate> sumByWeekAndCategory(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumByMonthForMerchant(
                TenantId tenantId, String normalizedMerchant, LocalDate startInclusive, LocalDate endExclusive) {
            if (!MERCHANT.equals(normalizedMerchant)) {
                return List.of();
            }
            return List.of(new MonthlyTotalAggregate(2026, 8, new BigDecimal("-42.00")));
        }

        @Override
        public long countByMerchant(
                TenantId tenantId, String normalizedMerchant, LocalDate startInclusive, LocalDate endExclusive) {
            return MERCHANT.equals(normalizedMerchant) ? 2 : 0;
        }

        @Override
        public List<Transaction> findPageFiltered(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, CategoryId categoryId,
                LocalDate cursorDate, TransactionId cursorId, int limit) {
            return List.of();
        }

        @Override
        public boolean delete(TenantId tenantId, TransactionId id) {
            return false;
        }
    }
}
