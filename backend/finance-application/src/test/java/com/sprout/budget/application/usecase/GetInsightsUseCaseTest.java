package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;

import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.MerchantSpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyCategorySpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyTotalAggregate;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class GetInsightsUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final CategoryId COFFEE_ID = CategoryId.parse("10000000-0000-0000-0000-00000000000a");
    private static final CategoryId INCOME_ID = CategoryId.parse("10000000-0000-0000-0000-000000000008");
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
    void positiveNetInExpenseCategoryDoesNotIncreaseIncome() {
        Category coffee = category(COFFEE_ID, "coffee");
        Category income = category(INCOME_ID, "income");

        Map<CategoryId, BigDecimal> raw = Map.of(
                COFFEE_ID, new BigDecimal("50"),
                INCOME_ID, new BigDecimal("2000")
        );

        GetInsightsUseCase useCase = new GetInsightsUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(coffee, income)),
                new StubTransactionRepository(raw),
                FIXED_CLOCK
        );

        var result = useCase.execute(InsightsPreset.THIS_MONTH, null, null);

        assertEquals(new BigDecimal("2000"), result.summary().income());
        assertEquals(BigDecimal.ZERO, result.summary().expenses());
    }

    @Test
    void refundsDoNotInflateIncome() {
        Category coffee = category(COFFEE_ID, "coffee");
        Category income = category(INCOME_ID, "income");

        Map<CategoryId, BigDecimal> raw = new HashMap<>();
        raw.put(COFFEE_ID, new BigDecimal("-100"));
        raw.put(INCOME_ID, new BigDecimal("2000"));

        GetInsightsUseCase useCase = new GetInsightsUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(coffee, income)),
                new StubTransactionRepository(raw),
                FIXED_CLOCK
        );

        var result = useCase.execute(InsightsPreset.THIS_MONTH, null, null);

        assertEquals(new BigDecimal("2000"), result.summary().income());
        assertEquals(new BigDecimal("100"), result.summary().expenses());
        assertEquals(new BigDecimal("1900"), result.summary().surplus());
    }

    @Test
    void sumExpensesMatchesExecuteSummary() {
        Category coffee = category(COFFEE_ID, "coffee");
        Map<CategoryId, BigDecimal> raw = Map.of(COFFEE_ID, new BigDecimal("-42"));

        StubTransactionRepository transactions = new StubTransactionRepository(raw);
        GetInsightsUseCase useCase = new GetInsightsUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(coffee)),
                transactions,
                FIXED_CLOCK
        );

        var periodStart = TODAY.withDayOfMonth(1);
        var periodEnd = periodStart.plusMonths(1);
        BigDecimal direct = useCase.sumExpenses(TENANT, periodStart, periodEnd);
        var result = useCase.execute(InsightsPreset.THIS_MONTH, null, null);

        assertEquals(result.summary().expenses(), direct);
    }

    @Test
    void trailingTwelveMonthsUsesTwelveMonthlyTrendBuckets() {
        Category coffee = category(COFFEE_ID, "coffee");
        Category income = category(INCOME_ID, "income");

        Map<CategoryId, BigDecimal> raw = Map.of(
                COFFEE_ID, new BigDecimal("-100"),
                INCOME_ID, new BigDecimal("2000")
        );

        GetInsightsUseCase useCase = new GetInsightsUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(coffee, income)),
                new StubTransactionRepository(raw),
                FIXED_CLOCK
        );

        var result = useCase.execute(InsightsPreset.TRAILING_12_MONTHS, null, null);

        assertEquals("monthly", result.trends().granularity());
        assertEquals(12, result.trends().spent().size());
        assertEquals(12, result.trends().saved().size());
        assertEquals(12, result.spend().monthlyBars().size());
    }

    @Test
    void thisMonthUsesWeeklyTrendBuckets() {
        Category coffee = category(COFFEE_ID, "coffee");
        Category income = category(INCOME_ID, "income");

        Map<CategoryId, BigDecimal> raw = Map.of(
                COFFEE_ID, new BigDecimal("-50"),
                INCOME_ID, new BigDecimal("1000")
        );

        GetInsightsUseCase useCase = new GetInsightsUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(coffee, income)),
                new StubTransactionRepository(raw),
                FIXED_CLOCK
        );

        var result = useCase.execute(InsightsPreset.THIS_MONTH, null, null);

        assertEquals("weekly", result.trends().granularity());
        assertNotNull(result.trends().spent());
        assertNotNull(result.trends().saved());
    }

    private static Category category(CategoryId id, String slug) {
        return new Category(
                id,
                TENANT,
                slug,
                slug,
                "icon",
                "#000000",
                0,
                true,
                null,
                Instant.parse("2026-01-01T00:00:00Z")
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
            return Optional.empty();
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

    private static final class StubTransactionRepository implements TransactionRepository {
        private final Map<CategoryId, BigDecimal> rawByCategory;

        private StubTransactionRepository(Map<CategoryId, BigDecimal> rawByCategory) {
            this.rawByCategory = rawByCategory;
        }

        @Override
        public com.sprout.budget.domain.transaction.Transaction save(
                com.sprout.budget.domain.transaction.Transaction transaction
        ) {
            return transaction;
        }

        @Override
        public Optional<com.sprout.budget.domain.transaction.Transaction> findById(
                TenantId tenantId,
                TransactionId id
        ) {
            return Optional.empty();
        }

        @Override
        public Optional<com.sprout.budget.domain.transaction.Transaction> findByDedupeFingerprint(
                TenantId tenantId,
                com.sprout.budget.domain.transaction.DedupeFingerprint fingerprint
        ) {
            return Optional.empty();
        }

        @Override
        public Optional<com.sprout.budget.domain.transaction.Transaction> findByWalletLegacyFingerprint(
                TenantId tenantId,
                com.sprout.budget.domain.transaction.DedupeFingerprint fingerprint
        ) {
            return Optional.empty();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.Transaction> findPage(
                TenantId tenantId,
                LocalDate cursorDate,
                TransactionId cursorId,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.Transaction> findPageInPeriod(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                LocalDate cursorDate,
                TransactionId cursorId,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.Transaction> findNeedsReviewPage(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                LocalDate cursorDate,
                TransactionId cursorId,
                int limit
        ) {
            return List.of();
        }

        @Override
        public long countNeedsReview(TenantId tenantId) {
            return 0;
        }

        @Override
        public long countNeedsReview(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return countNeedsReview(tenantId);
        }

        @Override
        public BigDecimal sumUncategorizedAmount(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return BigDecimal.ZERO;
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
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return rawByCategory;
        }

        @Override
        public long countInPeriod(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return 3;
        }

        @Override
        public List<MerchantSpendAggregate> sumByMerchant(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<MonthlyCategorySpendAggregate> sumByMonthAndCategory(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumByMonthForCategory(
                TenantId tenantId,
                CategoryId categoryId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumByMonthForUncategorized(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumExpensesByMonth(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                CategoryId incomeCategoryId
        ) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumIncomeByMonth(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                CategoryId incomeCategoryId
        ) {
            return List.of();
        }

        @Override
        public List<WeeklyCategorySpendAggregate> sumByWeekAndCategory(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<MonthlyTotalAggregate> sumByMonthForMerchant(
                TenantId tenantId,
                String normalizedMerchant,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public long countByMerchant(
                TenantId tenantId,
                String normalizedMerchant,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return 0;
        }

        @Override
        public List<Transaction> findPageFilteredByMerchant(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                String normalizedMerchant,
                LocalDate cursorDate,
                TransactionId cursorId,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<Transaction> findPageFiltered(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                CategoryId categoryId,
                LocalDate cursorDate,
                TransactionId cursorId,
                int limit
        ) {
            return List.of();
        }

        @Override
        public boolean delete(TenantId tenantId, TransactionId id) {
            return false;
        }
    }
}
