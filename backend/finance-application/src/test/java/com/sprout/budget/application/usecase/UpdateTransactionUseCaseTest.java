package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.application.command.UpdateTransactionCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.service.DedupeService;
import com.sprout.budget.domain.service.MerchantCategorizationService;
import com.sprout.budget.domain.service.MerchantNormalizer;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.TransactionSource;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Currency;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class UpdateTransactionUseCaseTest {

    @Test
    void amountUpdateWithoutCurrencyPreservesExistingCurrency() {
        TransactionId transactionId = TransactionId.generate();
        Money existingAmount = new Money(new BigDecimal("12.34"), Currency.getInstance("USD"));
        Transaction existing = Transaction.builder()
                .id(transactionId)
                .tenantId(TenantId.BOOTSTRAP)
                .amount(existingAmount)
                .merchant(MerchantName.of("Coffee Shop", "COFFEE SHOP"))
                .transactionDate(LocalDate.of(2026, 6, 1))
                .source(TransactionSource.MANUAL)
                .confidenceLevel(ConfidenceLevel.HIGH)
                .dedupeFingerprint(DedupeFingerprint.external("ext-1"))
                .createdAt(Instant.parse("2026-06-01T12:00:00Z"))
                .updatedAt(Instant.parse("2026-06-01T12:00:00Z"))
                .build();

        CapturingTransactionRepository repository = new CapturingTransactionRepository(existing);
        MerchantNormalizer merchantNormalizer = new MerchantNormalizer(MerchantRulePack.loadDefaults());
        UpdateTransactionUseCase useCase = new UpdateTransactionUseCase(
                () -> TenantId.BOOTSTRAP,
                repository,
                new EmptyCategoryRepository(),
                new EmptyMerchantRuleRepository(),
                merchantNormalizer,
                new DedupeService(merchantNormalizer),
                new MerchantCategorizationService(merchantNormalizer),
                new CurrencyResolver(() -> "CAD"),
                new LearnMerchantRuleUseCase(
                        new EmptyMerchantRuleRepository(),
                        repository,
                        merchantNormalizer,
                        new MerchantCategorizationService(merchantNormalizer)
                )
        );

        Optional<Transaction> updated = useCase.update(
                transactionId.value().toString(),
                new UpdateTransactionCommand(
                        null,
                        new BigDecimal("99.99"),
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        false
                )
        );

        assertTrue(updated.isPresent());
        assertEquals(new BigDecimal("99.99"), updated.get().amount().amount());
        assertEquals("USD", updated.get().amount().currency().getCurrencyCode());
        assertEquals("USD", repository.saved.amount().currency().getCurrencyCode());
    }

    private static final class CapturingTransactionRepository implements TransactionRepository {
        private final Transaction existing;
        private Transaction saved;

        private CapturingTransactionRepository(Transaction existing) {
            this.existing = existing;
        }

        @Override
        public Optional<Transaction> findById(TenantId tenantId, TransactionId id) {
            return Optional.of(existing);
        }

        @Override
        public Transaction save(Transaction transaction) {
            saved = transaction;
            return transaction;
        }

        @Override
        public Optional<Transaction> findByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
            return Optional.empty();
        }

        @Override
        public Optional<Transaction> findByWalletLegacyFingerprint(
                TenantId tenantId,
                DedupeFingerprint fingerprint
        ) {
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
            return Map.of();
        }

        @Override
        public long countInPeriod(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return 0;
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MerchantSpendAggregate> sumByMerchant(
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive, int limit) {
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
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumByMonthForCategory(
                TenantId tenantId, CategoryId categoryId, LocalDate startInclusive, LocalDate endExclusive) {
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
                TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive,
                CategoryId categoryId, LocalDate cursorDate, TransactionId cursorId, int limit) {
            return List.of();
        }

        @Override
        public boolean delete(TenantId tenantId, TransactionId id) {
            return false;
        }
    }

    private static final class EmptyCategoryRepository implements CategoryRepository {
        @Override
        public List<Category> findByTenant(TenantId tenantId) {
            return List.of();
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

    private static final class EmptyMerchantRuleRepository implements MerchantRuleRepository {
        @Override
        public List<MerchantRule> findActiveForTenant(TenantId tenantId) {
            return List.of();
        }

        @Override
        public Optional<MerchantRule> findById(TenantId tenantId, MerchantRuleId ruleId) {
            return Optional.empty();
        }

        @Override
        public MerchantRule save(MerchantRule rule) {
            return rule;
        }

        @Override
        public List<MerchantRule> findAllForTenant(TenantId tenantId) {
            return List.of();
        }

        @Override
        public Optional<MerchantRule> findByIdIncludingGlobal(MerchantRuleId ruleId) {
            return Optional.empty();
        }

        @Override
        public boolean delete(MerchantRuleId ruleId) {
            return false;
        }
    }
}
