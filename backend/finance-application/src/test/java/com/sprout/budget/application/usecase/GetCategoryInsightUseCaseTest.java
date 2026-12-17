package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.MerchantSpendAggregate;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.MonthlyCategorySpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyTotalAggregate;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.TransactionSource;
import com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class GetCategoryInsightUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final CategoryId UNCATEGORIZED_DB_ID =
            CategoryId.parse("10000000-0000-0000-0000-000000000009");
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
    void uncategorizedSlugUsesNullCategoryTransactions() {
        Category uncategorized = category(UNCATEGORIZED_DB_ID, "uncategorized");
        UncategorizedTransactionRepository repository = new UncategorizedTransactionRepository();
        GetInsightsUseCase insightsUseCase = new GetInsightsUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(uncategorized)),
                repository,
                FIXED_CLOCK
        );
        GetCategoryInsightUseCase useCase = new GetCategoryInsightUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(uncategorized)),
                repository,
                insightsUseCase,
                FIXED_CLOCK
        );

        var result = useCase.execute(
                UNCATEGORIZED_DB_ID.value().toString(),
                InsightsPreset.THIS_MONTH,
                null,
                null,
                null,
                50
        );

        assertTrue(result.isPresent());
        assertEquals(new BigDecimal("997.00"), result.get().totalSpent());
        assertEquals(1, result.get().transactions().size());
        assertEquals(
                GetCategorySummariesUseCase.UNCATEGORIZED_ID.value().toString(),
                result.get().categoryId()
        );
    }

    @Test
    void uncategorizedSentinelIdUsesNullCategoryTransactions() {
        UncategorizedTransactionRepository repository = new UncategorizedTransactionRepository();
        GetInsightsUseCase insightsUseCase = new GetInsightsUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of()),
                repository,
                FIXED_CLOCK
        );
        GetCategoryInsightUseCase useCase = new GetCategoryInsightUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of()),
                repository,
                insightsUseCase,
                FIXED_CLOCK
        );

        var result = useCase.execute(
                GetCategorySummariesUseCase.UNCATEGORIZED_ID.value().toString(),
                InsightsPreset.THIS_MONTH,
                null,
                null,
                null,
                50
        );

        assertTrue(result.isPresent());
        assertEquals(new BigDecimal("997.00"), result.get().totalSpent());
        assertEquals(1, result.get().transactions().size());
    }

    private static Category category(CategoryId id, String slug) {
        return new Category(
                id,
                TENANT,
                slug,
                slug,
                "icon",
                "#000000",
                1,
                true,
                null,
                Instant.EPOCH
        );
    }

    private static final class StubCategoryRepository implements CategoryRepository {
        private final List<Category> categories;

        private StubCategoryRepository(List<Category> categories) {
            this.categories = categories;
        }

        @Override
        public List<Category> findByTenant(TenantId tenantId) {
            return categories;
        }

        @Override
        public Optional<Category> findById(TenantId tenantId, CategoryId id) {
            return categories.stream().filter(c -> c.id().equals(id)).findFirst();
        }

        @Override
        public Optional<Category> findBySlug(TenantId tenantId, String slug) {
            return categories.stream().filter(c -> c.slug().equals(slug)).findFirst();
        }

        @Override
        public Optional<Category> findByNameIgnoreCase(TenantId tenantId, String name) {
            return Optional.empty();
        }

        @Override
        public Category save(Category category) {
            return category;
        }

        @Override
        public boolean delete(TenantId tenantId, CategoryId id) {
            return false;
        }
    }

    private static final class UncategorizedTransactionRepository implements TransactionRepository {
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
        public List<Transaction> findNeedsReviewPage(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive,
                LocalDate cursorDate, TransactionId cursorId, int limit) {
            return List.of(
                    Transaction.builder()
                            .id(TransactionId.generate())
                            .tenantId(TENANT)
                            .amount(Money.cad(new BigDecimal("-997.00")))
                            .merchant(MerchantName.of("misc", "MISC"))
                            .transactionDate(LocalDate.of(2026, 8, 15))
                            .source(TransactionSource.IMPORT)
                            .confidenceLevel(ConfidenceLevel.LOW_REVIEW)
                            .dedupeFingerprint(DedupeFingerprint.external("uncategorized-tx"))
                            .createdAt(Instant.EPOCH)
                            .updatedAt(Instant.EPOCH)
                            .build()
            );
        }

        @Override
        public long countNeedsReview(TenantId tenantId) {
            return 1;
        }

        @Override
        public long countNeedsReview(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return 1;
        }

        @Override
        public long countByTenant(TenantId tenantId) {
            return 1;
        }

        @Override
        public long countByCategory(TenantId tenantId, CategoryId categoryId) {
            return 0;
        }

        @Override
        public Map<CategoryId, BigDecimal> sumAmountByCategory(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return new HashMap<>();
        }

        @Override
        public BigDecimal sumUncategorizedAmount(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return new BigDecimal("-997.00");
        }

        @Override
        public long countInPeriod(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return 1;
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
            return List.of(new MonthlyTotalAggregate(2026, 8, new BigDecimal("-997.00")));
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
            return List.of();
        }

        @Override
        public long countByMerchant(
                TenantId tenantId, String normalizedMerchant, LocalDate startInclusive, LocalDate endExclusive) {
            return 0;
        }

        @Override
        public List<Transaction> findPageFilteredByMerchant(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, String normalizedMerchant,
                LocalDate cursorDate, TransactionId cursorId, int limit) {
            return List.of();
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
