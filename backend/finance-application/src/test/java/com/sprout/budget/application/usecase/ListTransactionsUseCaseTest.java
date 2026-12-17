package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import com.sprout.budget.application.insights.TransactionListPeriod;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.TransactionReviewPageResult;
import com.sprout.budget.application.result.TransactionPageResult;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.TransactionRepository;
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
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class ListTransactionsUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;

    @Test
    void listNeedsReviewReturnsOnlyUncategorizedTransactionsAndTotalCount() {
        TransactionId firstId = TransactionId.parse("20000000-0000-0000-0000-000000000001");
        TransactionId secondId = TransactionId.parse("20000000-0000-0000-0000-000000000002");
        TransactionId thirdId = TransactionId.parse("20000000-0000-0000-0000-000000000003");

        Transaction uncategorizedNewer = transaction(
                firstId,
                LocalDate.of(2026, 6, 12),
                "Tim Hortons",
                null
        );
        Transaction uncategorizedOlder = transaction(
                secondId,
                LocalDate.of(2026, 6, 10),
                "City Bus",
                null
        );
        Transaction categorized = transaction(
                thirdId,
                LocalDate.of(2026, 6, 9),
                "Payroll",
                CategoryId.parse("10000000-0000-0000-0000-000000000008")
        );

        NeedsReviewTransactionRepository repository = new NeedsReviewTransactionRepository(
                List.of(uncategorizedNewer, uncategorizedOlder, categorized)
        );
        ListTransactionsUseCase useCase = new ListTransactionsUseCase(() -> TENANT, repository);

        TransactionReviewPageResult page = useCase.listNeedsReview(null, 50);

        assertEquals(2, page.totalCount());
        assertEquals(2, page.transactions().size());
        assertEquals(firstId, page.transactions().get(0).id());
        assertEquals(secondId, page.transactions().get(1).id());
        assertNull(page.nextCursor());
    }

    @Test
    void listNeedsReviewPaginatesWithCursorAndTotalCount() {
        List<Transaction> all = new ArrayList<>();
        for (int i = 0; i < 3; i++) {
            all.add(transaction(
                    TransactionId.parse("30000000-0000-0000-0000-00000000000" + (i + 1)),
                    LocalDate.of(2026, 6, 20 - i),
                    "Merchant " + i,
                    null
            ));
        }

        NeedsReviewTransactionRepository repository = new NeedsReviewTransactionRepository(all);
        ListTransactionsUseCase useCase = new ListTransactionsUseCase(() -> TENANT, repository);

        TransactionReviewPageResult firstPage = useCase.listNeedsReview(null, 2);
        assertEquals(3, firstPage.totalCount());
        assertEquals(2, firstPage.transactions().size());
        assertEquals("2026-06-19|30000000-0000-0000-0000-000000000002", firstPage.nextCursor());

        TransactionReviewPageResult secondPage = useCase.listNeedsReview(firstPage.nextCursor(), 2);
        assertEquals(3, secondPage.totalCount());
        assertEquals(1, secondPage.transactions().size());
        assertNull(secondPage.nextCursor());
    }

    @Test
    void listFiltersByMonthPeriod() {
        Transaction august = transaction(
                TransactionId.parse("40000000-0000-0000-0000-000000000001"),
                LocalDate.of(2026, 8, 30),
                "August spend",
                CategoryId.parse("10000000-0000-0000-0000-000000000001")
        );
        Transaction july = transaction(
                TransactionId.parse("40000000-0000-0000-0000-000000000002"),
                LocalDate.of(2026, 7, 15),
                "July spend",
                CategoryId.parse("10000000-0000-0000-0000-000000000001")
        );

        FilteringTransactionRepository repository = new FilteringTransactionRepository(List.of(august, july));
        ListTransactionsUseCase useCase = new ListTransactionsUseCase(() -> TENANT, repository);

        TransactionPageResult page = useCase.list(
                null,
                50,
                TransactionListPeriod.forMonth(YearMonth.of(2026, 8))
        );

        assertEquals(1, page.transactions().size());
        assertEquals(august.id(), page.transactions().get(0).id());
        assertNull(page.nextCursor());
    }

    private static Transaction transaction(
            TransactionId id,
            LocalDate date,
            String merchant,
            CategoryId categoryId
    ) {
        return Transaction.builder()
                .id(id)
                .tenantId(TENANT)
                .amount(Money.cad(new BigDecimal("12.34")))
                .merchant(MerchantName.of(merchant, merchant.toUpperCase()))
                .transactionDate(date)
                .source(TransactionSource.IMPORT)
                .confidenceLevel(categoryId == null ? ConfidenceLevel.LOW_REVIEW : ConfidenceLevel.HIGH)
                .dedupeFingerprint(DedupeFingerprint.external(id.value().toString()))
                .categoryId(categoryId)
                .createdAt(Instant.parse("2026-06-01T12:00:00Z"))
                .updatedAt(Instant.parse("2026-06-01T12:00:00Z"))
                .build();
    }

    private static final class NeedsReviewTransactionRepository implements TransactionRepository {
        private final List<Transaction> transactions;

        private NeedsReviewTransactionRepository(List<Transaction> transactions) {
            this.transactions = transactions;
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
            List<Transaction> needsReview = transactions.stream()
                    .filter(tx -> tx.categoryId().isEmpty())
                    .sorted(Comparator
                            .comparing(Transaction::transactionDate).reversed()
                            .thenComparing(tx -> tx.id().value(), Comparator.reverseOrder()))
                    .toList();

            int start = 0;
            if (cursorDate != null && cursorId != null) {
                for (int i = 0; i < needsReview.size(); i++) {
                    Transaction tx = needsReview.get(i);
                    if (tx.transactionDate().equals(cursorDate) && tx.id().equals(cursorId)) {
                        start = i + 1;
                        break;
                    }
                }
            }

            int end = Math.min(start + limit, needsReview.size());
            return needsReview.subList(start, end);
        }

        @Override
        public long countNeedsReview(TenantId tenantId) {
            return transactions.stream()
                    .filter(tx -> tx.categoryId().isEmpty())
                    .count();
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
            return transactions.size();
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

    private static final class FilteringTransactionRepository implements TransactionRepository {
        private final List<Transaction> transactions;

        private FilteringTransactionRepository(List<Transaction> transactions) {
            this.transactions = transactions;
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
            return page(transactions, cursorDate, cursorId, limit);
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
            List<Transaction> inPeriod = transactions.stream()
                    .filter(tx -> !tx.transactionDate().isBefore(startInclusive))
                    .filter(tx -> tx.transactionDate().isBefore(endExclusive))
                    .toList();
            return page(inPeriod, cursorDate, cursorId, limit);
        }

        private static List<Transaction> page(
                List<Transaction> source,
                LocalDate cursorDate,
                TransactionId cursorId,
                int limit
        ) {
            List<Transaction> sorted = source.stream()
                    .sorted(Comparator
                            .comparing(Transaction::transactionDate).reversed()
                            .thenComparing(tx -> tx.id().value(), Comparator.reverseOrder()))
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
            return transactions.size();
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
}
