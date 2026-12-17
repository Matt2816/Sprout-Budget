package com.sprout.budget.domain.port;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantSpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyCategorySpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyTotalAggregate;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate;
import com.sprout.budget.domain.transaction.TransactionId;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;

public interface TransactionRepository {

    Transaction save(Transaction transaction);

    Optional<Transaction> findById(TenantId tenantId, TransactionId id);

    Optional<Transaction> findByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint);

    /**
     * All rows sharing a content fingerprint. Bank lines with different FITIDs may share one.
     */
    default List<Transaction> findAllByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
        return findByDedupeFingerprint(tenantId, fingerprint).stream().toList();
    }

    /**
     * Lookup by bank FITID / CSV Reference stored on {@code external_id}.
     */
    default Optional<Transaction> findByExternalId(TenantId tenantId, String externalId) {
        return Optional.empty();
    }

    Optional<Transaction> findByWalletLegacyFingerprint(TenantId tenantId, DedupeFingerprint fingerprint);

    List<Transaction> findPage(
            TenantId tenantId,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    );

    List<Transaction> findPageInPeriod(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    );

    List<Transaction> findNeedsReviewPage(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    );

    long countNeedsReview(TenantId tenantId);

    long countNeedsReview(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    long countByTenant(TenantId tenantId);

    long countByCategory(TenantId tenantId, CategoryId categoryId);

    Map<CategoryId, BigDecimal> sumAmountByCategory(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    BigDecimal sumUncategorizedAmount(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    long countInPeriod(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive);

    List<MerchantSpendAggregate> sumByMerchant(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            int limit
    );

    /**
     * Top merchants for a single category (e.g. income sources), ordered by absolute
     * signed total descending so positive income ranks first.
     */
    List<MerchantSpendAggregate> sumByMerchantForCategory(
            TenantId tenantId,
            CategoryId categoryId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            int limit
    );

    List<MonthlyCategorySpendAggregate> sumByMonthAndCategory(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    List<MonthlyTotalAggregate> sumByMonthForCategory(
            TenantId tenantId,
            CategoryId categoryId,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    List<MonthlyTotalAggregate> sumByMonthForUncategorized(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    List<MonthlyTotalAggregate> sumExpensesByMonth(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            CategoryId incomeCategoryId
    );

    List<MonthlyTotalAggregate> sumIncomeByMonth(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            CategoryId incomeCategoryId
    );

    List<WeeklyCategorySpendAggregate> sumByWeekAndCategory(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    List<MonthlyTotalAggregate> sumByMonthForMerchant(
            TenantId tenantId,
            String normalizedMerchant,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    long countByMerchant(
            TenantId tenantId,
            String normalizedMerchant,
            LocalDate startInclusive,
            LocalDate endExclusive
    );

    List<Transaction> findPageFilteredByMerchant(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            String normalizedMerchant,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    );

    List<Transaction> findPageFiltered(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            CategoryId categoryId,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    );

    boolean delete(TenantId tenantId, TransactionId id);
}
