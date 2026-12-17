package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MatchType;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.port.TransactionRepository;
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
import java.util.ArrayList;
import java.util.Currency;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class LearnMerchantRuleUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final CategoryId DINING = CategoryId.parse("00000000-0000-4000-8000-000000000001");

    private final MerchantNormalizer merchantNormalizer = new MerchantNormalizer(MerchantRulePack.loadDefaults());
    private final MerchantCategorizationService categorizationService =
            new MerchantCategorizationService(merchantNormalizer);
    private InMemoryMerchantRuleRepository merchantRuleRepository;
    private InMemoryTransactionRepository transactionRepository;
    private LearnMerchantRuleUseCase useCase;

    @BeforeEach
    void setUp() {
        merchantRuleRepository = new InMemoryMerchantRuleRepository();
        transactionRepository = new InMemoryTransactionRepository();
        useCase = new LearnMerchantRuleUseCase(
                merchantRuleRepository,
                transactionRepository,
                merchantNormalizer,
                categorizationService
        );
    }

    @Test
    void createsRuleFromNormalizedMerchantWhenTransactionWasUncategorized() {
        MerchantName merchant = MerchantName.of(
                "Chipotle Mexican Grill Canada",
                merchantNormalizer.normalize("Chipotle Mexican Grill Canada")
        );

        Optional<MerchantRule> created = useCase.learnFromCategorization(
                TENANT,
                merchant,
                DINING,
                true
        );

        assertTrue(created.isPresent());
        assertEquals("CHIPOTLE MEXICAN GRILL", created.get().pattern());
        assertEquals(MatchType.CONTAINS, created.get().matchType());
        assertEquals(DINING, created.get().categoryId());
        assertEquals(1, merchantRuleRepository.savedRules.size());
    }

    @Test
    void learnsContainsRuleForMerchantNameWithUnclosedParenthesis() {
        MerchantName merchant = MerchantName.of(
                "ZEHRS - (NIAGARA FOOD PLU",
                merchantNormalizer.normalize("ZEHRS - (NIAGARA FOOD PLU")
        );

        Optional<MerchantRule> created = useCase.learnFromCategorization(
                TENANT,
                merchant,
                DINING,
                true
        );

        assertTrue(created.isPresent());
        assertEquals(MatchType.CONTAINS, created.get().matchType());
    }

    @Test
    void doesNotCreateRuleWhenTransactionAlreadyHadCategory() {
        MerchantName merchant = MerchantName.of("Starbucks", "STARBUCKS");

        Optional<MerchantRule> created = useCase.learnFromCategorization(
                TENANT,
                merchant,
                DINING,
                false
        );

        assertTrue(created.isEmpty());
        assertEquals(0, merchantRuleRepository.savedRules.size());
    }

    @Test
    void doesNotCreateDuplicateRuleWhenSameMerchantCategorizedTwice() {
        MerchantName canadaMerchant = MerchantName.of(
                "Chipotle Mexican Grill Canada",
                merchantNormalizer.normalize("Chipotle Mexican Grill Canada")
        );
        MerchantName torontoMerchant = MerchantName.of(
                "Chipotle Mexican Grill Toronto",
                merchantNormalizer.normalize("Chipotle Mexican Grill Toronto")
        );

        Optional<MerchantRule> first = useCase.learnFromCategorization(
                TENANT,
                canadaMerchant,
                DINING,
                true
        );
        Optional<MerchantRule> second = useCase.learnFromCategorization(
                TENANT,
                torontoMerchant,
                DINING,
                true
        );

        assertTrue(first.isPresent());
        assertTrue(second.isEmpty());
        assertEquals(1, merchantRuleRepository.savedRules.size());
    }

    @Test
    void duplicateCheckUsesNormalizedPatternNotSinglePassPattern() {
        MerchantName walMartHyphen = MerchantName.of(
                "WAL-MART",
                merchantNormalizer.normalize("WAL-MART")
        );
        assertEquals("walmart", walMartHyphen.normalized());
        assertEquals("walmart", categorizationService.normalizePattern(walMartHyphen.normalized()));

        Optional<MerchantRule> first = useCase.learnFromCategorization(
                TENANT,
                walMartHyphen,
                DINING,
                true
        );
        Optional<MerchantRule> second = useCase.learnFromCategorization(
                TENANT,
                MerchantName.of("WAL-MART", merchantNormalizer.normalize("WAL-MART")),
                DINING,
                true
        );

        assertTrue(first.isPresent());
        assertTrue(second.isEmpty());
        assertEquals(1, merchantRuleRepository.savedRules.size());
        assertEquals("walmart", merchantRuleRepository.savedRules.getFirst().normalizedPattern());
    }

    @Test
    void backfillsMatchingReviewQueueTransactions() {
        MerchantName canadaMerchant = MerchantName.of(
                "Chipotle Mexican Grill Canada",
                merchantNormalizer.normalize("Chipotle Mexican Grill Canada")
        );
        MerchantName torontoMerchant = MerchantName.of(
                "Chipotle Mexican Grill Toronto",
                merchantNormalizer.normalize("Chipotle Mexican Grill Toronto")
        );

        Transaction torontoTx = uncategorizedTransaction(TransactionId.generate(), torontoMerchant);
        transactionRepository.needsReview.add(torontoTx);

        useCase.learnFromCategorization(TENANT, canadaMerchant, DINING, true);

        Transaction backfilled = transactionRepository.savedTransactions.stream()
                .filter(tx -> tx.id().equals(torontoTx.id()))
                .findFirst()
                .orElseThrow();
        assertEquals(DINING, backfilled.categoryId().orElseThrow());
    }

    @Test
    void updateCategoryUseCaseLearnsRuleAndBackfills() {
        CategoryId dining = DINING;
        CategoryRepository categories = new StubCategoryRepository();

        MerchantName canadaMerchant = MerchantName.of(
                "Chipotle Mexican Grill Canada",
                merchantNormalizer.normalize("Chipotle Mexican Grill Canada")
        );
        MerchantName torontoMerchant = MerchantName.of(
                "Chipotle Mexican Grill Toronto",
                merchantNormalizer.normalize("Chipotle Mexican Grill Toronto")
        );

        TransactionId canadaId = TransactionId.generate();
        TransactionId torontoId = TransactionId.generate();
        Transaction canadaTx = uncategorizedTransaction(canadaId, canadaMerchant);
        Transaction torontoTx = uncategorizedTransaction(torontoId, torontoMerchant);
        transactionRepository.byId.put(canadaTx.id(), canadaTx);
        transactionRepository.needsReview.add(torontoTx);

        UpdateTransactionCategoryUseCase updateCategoryUseCase = new UpdateTransactionCategoryUseCase(
                () -> TENANT,
                transactionRepository,
                categories,
                useCase
        );

        Optional<Transaction> updated = updateCategoryUseCase.updateCategory(
                canadaTx.id().value().toString(),
                dining.value().toString()
        );

        assertTrue(updated.isPresent());
        assertEquals(dining, updated.get().categoryId().orElseThrow());
        assertEquals(1, merchantRuleRepository.savedRules.size());

        Transaction backfilled = transactionRepository.savedTransactions.stream()
                .filter(tx -> tx.id().equals(torontoTx.id()))
                .findFirst()
                .orElseThrow();
        assertEquals(dining, backfilled.categoryId().orElseThrow());
    }

    private static Transaction uncategorizedTransaction(TransactionId id, MerchantName merchant) {
        return Transaction.builder()
                .id(id)
                .tenantId(TENANT)
                .amount(new Money(new BigDecimal("15.00"), Currency.getInstance("CAD")))
                .merchant(merchant)
                .transactionDate(LocalDate.of(2026, 8, 29))
                .source(TransactionSource.WALLET)
                .confidenceLevel(ConfidenceLevel.LOW_REVIEW)
                .dedupeFingerprint(DedupeFingerprint.external(id.value().toString()))
                .createdAt(Instant.parse("2026-08-29T12:00:00Z"))
                .updatedAt(Instant.parse("2026-08-29T12:00:00Z"))
                .build();
    }

    private static final class StubCategoryRepository implements CategoryRepository {
        @Override
        public List<Category> findByTenant(TenantId tenantId) {
            return List.of();
        }

        @Override
        public Optional<Category> findById(TenantId tenantId, CategoryId categoryId) {
            return Optional.of(
                    new Category(
                            categoryId,
                            tenantId,
                            "dining",
                            "Dining",
                            null,
                            null,
                            1,
                            false,
                            null,
                            Instant.parse("2026-01-01T00:00:00Z")
                    )
            );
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

    private static final class InMemoryMerchantRuleRepository implements MerchantRuleRepository {
        private final List<MerchantRule> savedRules = new ArrayList<>();

        @Override
        public List<MerchantRule> findActiveForTenant(TenantId tenantId) {
            return List.copyOf(savedRules);
        }

        @Override
        public Optional<MerchantRule> findById(TenantId tenantId, MerchantRuleId ruleId) {
            return savedRules.stream().filter(rule -> rule.id().equals(ruleId)).findFirst();
        }

        @Override
        public MerchantRule save(MerchantRule rule) {
            savedRules.add(rule);
            return rule;
        }

        @Override
        public List<MerchantRule> findAllForTenant(TenantId tenantId) {
            return findActiveForTenant(tenantId);
        }

        @Override
        public Optional<MerchantRule> findByIdIncludingGlobal(MerchantRuleId ruleId) {
            return findById(TenantId.BOOTSTRAP, ruleId);
        }

        @Override
        public boolean delete(MerchantRuleId ruleId) {
            return savedRules.removeIf(rule -> rule.id().equals(ruleId));
        }
    }

    private static final class InMemoryTransactionRepository implements TransactionRepository {
        private final Map<TransactionId, Transaction> byId = new java.util.HashMap<>();
        private final List<Transaction> needsReview = new ArrayList<>();
        private final List<Transaction> savedTransactions = new ArrayList<>();

        @Override
        public Transaction save(Transaction transaction) {
            byId.put(transaction.id(), transaction);
            savedTransactions.add(transaction);
            needsReview.removeIf(tx -> tx.id().equals(transaction.id()));
            if (transaction.categoryId().isEmpty()) {
                needsReview.add(transaction);
            }
            return transaction;
        }

        @Override
        public Optional<Transaction> findById(TenantId tenantId, TransactionId id) {
            return Optional.ofNullable(byId.get(id));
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
            List<Transaction> sorted = needsReview.stream()
                    .sorted((a, b) -> {
                        int dateCompare = b.transactionDate().compareTo(a.transactionDate());
                        if (dateCompare != 0) {
                            return dateCompare;
                        }
                        return b.id().value().compareTo(a.id().value());
                    })
                    .toList();

            int start = 0;
            if (cursorDate != null && cursorId != null) {
                for (int i = 0; i < sorted.size(); i++) {
                    Transaction tx = sorted.get(i);
                    if (tx.transactionDate().equals(cursorDate) && tx.id().equals(cursorId)) {
                        start = i + 1;
                        break;
                    }
                }
            }

            int end = Math.min(start + limit, sorted.size());
            return sorted.subList(start, end);
        }

        @Override
        public long countNeedsReview(TenantId tenantId) {
            return needsReview.size();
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
            return byId.size();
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
            return byId.remove(id) != null;
        }
    }
}
