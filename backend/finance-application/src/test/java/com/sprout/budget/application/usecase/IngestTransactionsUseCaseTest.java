package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.port.WalletNoteParserPort;
import com.sprout.budget.application.result.IngestTransactionResult;
import com.sprout.budget.application.wallet.ParsedWalletNote;
import com.sprout.budget.application.wallet.WalletNoteBatchParseResult;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MerchantRule;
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
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.TransactionSource;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class IngestTransactionsUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final LocalDate DATE = LocalDate.of(2026, 12, 9);

    private InMemoryTransactionRepository transactions;
    private IngestTransactionsUseCase useCase;

    @BeforeEach
    void setUp() {
        transactions = new InMemoryTransactionRepository();
        MerchantNormalizer normalizer = new MerchantNormalizer(MerchantRulePack.loadDefaults());
        DedupeService dedupeService = new DedupeService(normalizer);
        useCase = new IngestTransactionsUseCase(
                () -> TENANT,
                transactions,
                new EmptyMerchantRuleRepository(),
                new EmptyCategoryRepository(),
                normalizer,
                dedupeService,
                new MerchantCategorizationService(normalizer),
                new NoopWalletNoteParser(),
                new CurrencyResolver(() -> "CAD")
        );
    }

    @Test
    void reimportSameFitidIsDuplicate() {
        IngestTransactionCommand first = importCommand("Harvest Green", "-15.93", "AT-1");
        assertInserted(useCase.ingest(first));

        IngestTransactionResult second = useCase.ingest(importCommand("Harvest Green", "-15.93", "AT-1"));
        assertEquals("duplicate", second.status());
        assertEquals(1, transactions.saved.size());
    }

    @Test
    void importMatchesExistingWalletByContentFingerprint() {
        assertInserted(useCase.ingest(walletCommand("Harvest Green", "-15.93")));

        IngestTransactionResult imported = useCase.ingest(
                importCommand("HARVEST GREEN           Toronto", "-15.93", "AT-NEW")
        );
        assertEquals("duplicate", imported.status());
        assertEquals(1, transactions.saved.size());
        assertEquals(TransactionSource.WALLET, transactions.saved.getFirst().source());
    }

    @Test
    void differentFitidsWithSameContentAreBothKept() {
        assertInserted(useCase.ingest(importCommand("Tim Hortons", "-2.25", "AT-A")));

        IngestTransactionResult second = useCase.ingest(importCommand("Tim Hortons", "-2.25", "AT-B"));
        assertInserted(second);
        assertEquals(2, transactions.saved.size());
        assertNotEquals(
                transactions.saved.get(0).externalId(),
                transactions.saved.get(1).externalId()
        );
        assertEquals(
                transactions.saved.get(0).dedupeFingerprint().value(),
                transactions.saved.get(1).dedupeFingerprint().value()
        );
    }

    @Test
    void walletAfterImportMatchesByContentFingerprint() {
        assertInserted(useCase.ingest(importCommand("Indigo", "-18.08", "AT-INDIGO")));

        IngestTransactionResult wallet = useCase.ingest(walletCommand("Indigo", "-18.08"));
        assertEquals("duplicate", wallet.status());
        assertEquals(1, transactions.saved.size());
        assertEquals(TransactionSource.IMPORT, transactions.saved.getFirst().source());
    }

    @Test
    void bulkBatchKeepsDifferentFitidsWithSameContent() {
        Set<String> batchKeys = new HashSet<>();
        IngestTransactionResult first = useCase.ingestBulkRow(
                importCommand("Tim Hortons", "-2.25", "AT-A"),
                batchKeys
        );
        IngestTransactionResult second = useCase.ingestBulkRow(
                importCommand("Tim Hortons", "-2.25", "AT-B"),
                batchKeys
        );

        assertInserted(first);
        assertInserted(second);
        assertEquals(2, batchKeys.size());
        assertEquals(2, transactions.saved.size());
    }

    @Test
    void importedRowsStoreContentFingerprintNotExtPrefix() {
        IngestTransactionResult result = useCase.ingest(importCommand("Indigo", "-18.08", "AT-1"));
        assertInserted(result);
        assertTrue(result.transaction().externalId().isPresent());
        assertEquals("AT-1", result.transaction().externalId().orElseThrow());
        assertTrue(!result.transaction().dedupeFingerprint().value().startsWith("ext:"));
    }

    private static void assertInserted(IngestTransactionResult result) {
        assertTrue(
                "created".equals(result.status()) || "review".equals(result.status()),
                () -> "expected created/review but was " + result.status()
        );
    }

    private static IngestTransactionCommand importCommand(String merchant, String amount, String externalId) {
        return new IngestTransactionCommand(
                merchant,
                new BigDecimal(amount),
                "CAD",
                DATE,
                TransactionSource.IMPORT,
                ConfidenceLevel.HIGH,
                null,
                externalId,
                null,
                null,
                null
        );
    }

    private static IngestTransactionCommand walletCommand(String merchant, String amount) {
        return new IngestTransactionCommand(
                merchant,
                new BigDecimal(amount),
                "CAD",
                DATE,
                TransactionSource.WALLET,
                ConfidenceLevel.HIGH,
                null,
                null,
                null,
                null,
                null
        );
    }

    private static final class InMemoryTransactionRepository implements TransactionRepository {
        private final List<Transaction> saved = new ArrayList<>();
        private final Map<String, Transaction> byExternalId = new HashMap<>();
        private final Map<String, List<Transaction>> byContentFingerprint = new HashMap<>();

        @Override
        public Transaction save(Transaction transaction) {
            saved.add(transaction);
            transaction.externalId().ifPresent(id -> byExternalId.put(id, transaction));
            byContentFingerprint
                    .computeIfAbsent(transaction.dedupeFingerprint().value(), key -> new ArrayList<>())
                    .add(transaction);
            return transaction;
        }

        @Override
        public Optional<Transaction> findById(TenantId tenantId, TransactionId id) {
            return saved.stream().filter(tx -> tx.id().equals(id)).findFirst();
        }

        @Override
        public Optional<Transaction> findByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
            return findAllByDedupeFingerprint(tenantId, fingerprint).stream().findFirst();
        }

        @Override
        public List<Transaction> findAllByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
            return List.copyOf(byContentFingerprint.getOrDefault(fingerprint.value(), List.of()));
        }

        @Override
        public Optional<Transaction> findByExternalId(TenantId tenantId, String externalId) {
            return Optional.ofNullable(byExternalId.get(externalId));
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
            return 0;
        }

        @Override
        public long countByTenant(TenantId tenantId) {
            return saved.size();
        }

        @Override
        public long countByCategory(TenantId tenantId, CategoryId categoryId) {
            return 0;
        }

        @Override
        public Map<CategoryId, java.math.BigDecimal> sumAmountByCategory(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return Map.of();
        }

        @Override
        public java.math.BigDecimal sumUncategorizedAmount(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return java.math.BigDecimal.ZERO;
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
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumExpensesByMonth(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                CategoryId incomeCategoryId
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumIncomeByMonth(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive,
                CategoryId incomeCategoryId
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate> sumByWeekAndCategory(
                TenantId tenantId,
                LocalDate startInclusive,
                LocalDate endExclusive
        ) {
            return List.of();
        }

        @Override
        public List<com.sprout.budget.domain.transaction.MonthlyTotalAggregate> sumByMonthForMerchant(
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

    private static final class EmptyMerchantRuleRepository implements MerchantRuleRepository {
        @Override
        public List<MerchantRule> findActiveForTenant(TenantId tenantId) {
            return List.of();
        }

        @Override
        public Optional<MerchantRule> findById(
                TenantId tenantId,
                com.sprout.budget.domain.merchant.MerchantRuleId ruleId
        ) {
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
        public Optional<MerchantRule> findByIdIncludingGlobal(
                com.sprout.budget.domain.merchant.MerchantRuleId ruleId
        ) {
            return Optional.empty();
        }

        @Override
        public boolean delete(com.sprout.budget.domain.merchant.MerchantRuleId ruleId) {
            return false;
        }
    }

    private static final class EmptyCategoryRepository implements CategoryRepository {
        @Override
        public List<com.sprout.budget.domain.category.Category> findByTenant(TenantId tenantId) {
            return List.of();
        }

        @Override
        public Optional<com.sprout.budget.domain.category.Category> findById(TenantId tenantId, CategoryId id) {
            return Optional.empty();
        }

        @Override
        public Optional<com.sprout.budget.domain.category.Category> findBySlug(TenantId tenantId, String slug) {
            return Optional.empty();
        }

        @Override
        public Optional<com.sprout.budget.domain.category.Category> findByNameIgnoreCase(
                TenantId tenantId,
                String name
        ) {
            return Optional.empty();
        }

        @Override
        public com.sprout.budget.domain.category.Category save(com.sprout.budget.domain.category.Category category) {
            return category;
        }

        @Override
        public boolean delete(TenantId tenantId, CategoryId categoryId) {
            return false;
        }
    }

    private static final class NoopWalletNoteParser implements WalletNoteParserPort {
        @Override
        public Optional<ParsedWalletNote> parseSingle(String content) {
            return Optional.empty();
        }

        @Override
        public WalletNoteBatchParseResult parseBatch(String content) {
            return new WalletNoteBatchParseResult(List.of(), 0);
        }

        @Override
        public Optional<ParsedWalletNote> buildFromFields(
                String name,
                String merchant,
                String amount,
                String date,
                String location
        ) {
            return Optional.empty();
        }
    }
}
