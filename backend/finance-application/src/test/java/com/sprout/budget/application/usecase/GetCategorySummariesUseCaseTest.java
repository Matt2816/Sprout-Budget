package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.BudgetStatus;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class GetCategorySummariesUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final CategoryId COFFEE_ID = CategoryId.parse("10000000-0000-0000-0000-00000000000a");
    private static final CategoryId INCOME_ID = CategoryId.parse("10000000-0000-0000-0000-000000000008");

    @Test
    void expenseSpendIsReportedAsPositiveMagnitude() {
        Category coffee = category(COFFEE_ID, "coffee", "Coffee", new BigDecimal("200"));

        Map<CategoryId, BigDecimal> spend = new HashMap<>();
        spend.put(COFFEE_ID, new BigDecimal("-180"));

        GetCategorySummariesUseCase useCase = new GetCategorySummariesUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(coffee)),
                new StubTransactionRepository(spend)
        );

        var result = useCase.execute(YearMonth.of(2026, 6));

        var coffeeSummary = result.categories().stream()
                .filter(item -> item.category().id().equals(COFFEE_ID))
                .findFirst()
                .orElseThrow();
        assertEquals(new BigDecimal("180"), coffeeSummary.spentThisMonth());
        assertEquals(BudgetStatus.WARN, coffeeSummary.budgetStatus());
        assertEquals(new BigDecimal("20"), coffeeSummary.remaining());
        assertNull(coffeeSummary.overAmount());
    }

    @Test
    void incomeCategoryAlwaysReportsZeroSpend() {
        Category coffee = category(COFFEE_ID, "coffee", "Coffee", new BigDecimal("200"));
        Category income = category(INCOME_ID, "income", "Income", null);

        Map<CategoryId, BigDecimal> spend = new HashMap<>();
        spend.put(COFFEE_ID, new BigDecimal("-180"));
        spend.put(INCOME_ID, new BigDecimal("3500"));

        GetCategorySummariesUseCase useCase = new GetCategorySummariesUseCase(
                () -> TENANT,
                new StubCategoryRepository(List.of(coffee, income)),
                new StubTransactionRepository(spend)
        );

        var result = useCase.execute(YearMonth.of(2026, 6));

        assertEquals(LocalDate.of(2026, 6, 1), result.periodStart());
        assertEquals(LocalDate.of(2026, 7, 1), result.periodEnd());

        var coffeeSummary = result.categories().stream()
                .filter(item -> item.category().id().equals(COFFEE_ID))
                .findFirst()
                .orElseThrow();
        assertEquals(new BigDecimal("180"), coffeeSummary.spentThisMonth());
        assertEquals(BudgetStatus.WARN, coffeeSummary.budgetStatus());
        assertEquals(new BigDecimal("20"), coffeeSummary.remaining());
        assertNull(coffeeSummary.overAmount());

        var incomeSummary = result.categories().stream()
                .filter(item -> item.category().id().equals(INCOME_ID))
                .findFirst()
                .orElseThrow();
        assertEquals(BigDecimal.ZERO, incomeSummary.spentThisMonth());
    }

    private static Category category(CategoryId id, String slug, String name, BigDecimal budget) {
        return new Category(
                id,
                TENANT,
                slug,
                name,
                "icon",
                "#000000",
                10,
                true,
                budget,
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
        public Optional<Category> findById(TenantId tenantId, CategoryId categoryId) {
            return Optional.empty();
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
        public boolean delete(TenantId tenantId, CategoryId categoryId) {
            return false;
        }
    }

    private static final class StubTransactionRepository implements TransactionRepository {
        private final Map<CategoryId, BigDecimal> spend;

        private StubTransactionRepository(Map<CategoryId, BigDecimal> spend) {
            this.spend = spend;
        }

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
                TenantId tenantId,
                LocalDate cursorDate,
                TransactionId cursorId,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<Transaction> findPageInPeriod(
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
        public List<Transaction> findNeedsReviewPage(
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
            return spend;
        }

        @Override
        public long countInPeriod(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return 0;
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MerchantSpendAggregate> sumByMerchant(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MerchantSpendAggregate> sumByMerchantForCategory(
                TenantId tenantId,
                CategoryId categoryId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                int limit
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyCategorySpendAggregate> sumByMonthAndCategory(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumByMonthForCategory(
                TenantId tenantId,
                CategoryId categoryId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumByMonthForUncategorized(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumExpensesByMonth(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, CategoryId incomeCategoryId) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumIncomeByMonth(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, CategoryId incomeCategoryId) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate> sumByWeekAndCategory(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumByMonthForMerchant(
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
