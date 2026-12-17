package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.TransactionEntity;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface TransactionJpaRepository extends JpaRepository<TransactionEntity, UUID> {

    Optional<TransactionEntity> findByTenantIdAndId(UUID tenantId, UUID id);

    List<TransactionEntity> findAllByTenantIdAndDedupeFingerprint(UUID tenantId, String dedupeFingerprint);

    Optional<TransactionEntity> findByTenantIdAndExternalId(UUID tenantId, String externalId);

    Optional<TransactionEntity> findByTenantIdAndWalletLegacyFingerprint(UUID tenantId, String walletLegacyFingerprint);

    long countByTenantId(UUID tenantId);

    long countByTenantIdAndCategoryId(UUID tenantId, UUID categoryId);

    List<TransactionEntity> findByTenantIdOrderByTransactionDateDescIdDesc(UUID tenantId, Pageable pageable);

    List<TransactionEntity> findByTenantIdAndCategoryIdIsNullOrderByTransactionDateDescIdDesc(
            UUID tenantId,
            Pageable pageable
    );

    @Query("""
            SELECT t FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND (
                t.transactionDate < :cursorDate
                OR (t.transactionDate = :cursorDate AND t.id < :cursorId)
              )
            ORDER BY t.transactionDate DESC, t.id DESC
            """)
    List<TransactionEntity> findPageAfterCursor(
            @Param("tenantId") UUID tenantId,
            @Param("cursorDate") LocalDate cursorDate,
            @Param("cursorId") UUID cursorId,
            Pageable pageable
    );

    @Query("""
            SELECT t FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId IS NULL
              AND (
                t.transactionDate < :cursorDate
                OR (t.transactionDate = :cursorDate AND t.id < :cursorId)
              )
            ORDER BY t.transactionDate DESC, t.id DESC
            """)
    List<TransactionEntity> findNeedsReviewPageAfterCursor(
            @Param("tenantId") UUID tenantId,
            @Param("cursorDate") LocalDate cursorDate,
            @Param("cursorId") UUID cursorId,
            Pageable pageable
    );

    long countByTenantIdAndCategoryIdIsNull(UUID tenantId);

    @Query("""
            SELECT COUNT(t) FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId IS NULL
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            """)
    long countNeedsReviewInPeriod(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    List<TransactionEntity> findByTenantIdAndCategoryIdIsNullAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
            UUID tenantId,
            LocalDate start,
            LocalDate end,
            Pageable pageable
    );

    @Query("""
            SELECT t FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId IS NULL
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
              AND (
                t.transactionDate < :cursorDate
                OR (t.transactionDate = :cursorDate AND t.id < :cursorId)
              )
            ORDER BY t.transactionDate DESC, t.id DESC
            """)
    List<TransactionEntity> findNeedsReviewInPeriodAfterCursor(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            @Param("cursorDate") LocalDate cursorDate,
            @Param("cursorId") UUID cursorId,
            Pageable pageable
    );

    long deleteByTenantIdAndId(UUID tenantId, UUID id);

    @Query("""
            SELECT t.categoryId AS categoryId, SUM(t.amount) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId IS NOT NULL
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY t.categoryId
            """)
    List<CategorySpendProjection> sumAmountByCategory(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query("""
            SELECT COALESCE(SUM(t.amount), 0)
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId IS NULL
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            """)
    java.math.BigDecimal sumUncategorizedAmount(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query("""
            SELECT COUNT(t) FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            """)
    long countInPeriod(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query("""
            SELECT t.normalizedMerchant AS merchant, SUM(t.amount) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.normalizedMerchant IS NOT NULL
              AND t.normalizedMerchant <> ''
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY t.normalizedMerchant
            HAVING SUM(t.amount) < 0
            ORDER BY SUM(t.amount) ASC
            """)
    List<MerchantSpendProjection> sumByMerchant(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            Pageable pageable
    );

    @Query("""
            SELECT t.normalizedMerchant AS merchant, SUM(t.amount) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId = :categoryId
              AND t.normalizedMerchant IS NOT NULL
              AND t.normalizedMerchant <> ''
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY t.normalizedMerchant
            HAVING SUM(t.amount) > 0
            ORDER BY SUM(t.amount) DESC
            """)
    List<MerchantSpendProjection> sumByMerchantForCategory(
            @Param("tenantId") UUID tenantId,
            @Param("categoryId") UUID categoryId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            Pageable pageable
    );

    @Query("""
            SELECT YEAR(t.transactionDate) AS year,
                   MONTH(t.transactionDate) AS month,
                   t.categoryId AS categoryId,
                   SUM(t.amount) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId IS NOT NULL
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY YEAR(t.transactionDate), MONTH(t.transactionDate), t.categoryId
            """)
    List<MonthlyCategorySpendProjection> sumByMonthAndCategory(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query("""
            SELECT YEAR(t.transactionDate) AS year,
                   MONTH(t.transactionDate) AS month,
                   SUM(t.amount) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId = :categoryId
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY YEAR(t.transactionDate), MONTH(t.transactionDate)
            ORDER BY YEAR(t.transactionDate), MONTH(t.transactionDate)
            """)
    List<MonthlyTotalProjection> sumByMonthForCategory(
            @Param("tenantId") UUID tenantId,
            @Param("categoryId") UUID categoryId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query("""
            SELECT YEAR(t.transactionDate) AS year,
                   MONTH(t.transactionDate) AS month,
                   SUM(t.amount) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId IS NULL
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY YEAR(t.transactionDate), MONTH(t.transactionDate)
            ORDER BY YEAR(t.transactionDate), MONTH(t.transactionDate)
            """)
    List<MonthlyTotalProjection> sumByMonthForUncategorized(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query(value = """
            SELECT CAST(EXTRACT(ISOYEAR FROM t.transaction_date) AS integer) AS year,
                   CAST(EXTRACT(MONTH FROM t.transaction_date) AS integer) AS month,
                   SUM(t.amount) AS total
            FROM transactions t
            WHERE t.tenant_id = :tenantId
              AND t.category_id IS NOT NULL
              AND (:incomeCategoryId IS NULL OR t.category_id <> :incomeCategoryId)
              AND t.transaction_date >= :start
              AND t.transaction_date < :end
            GROUP BY 1, 2
            ORDER BY 1, 2
            """, nativeQuery = true)
    List<MonthlyTotalProjection> sumExpensesByMonth(
            @Param("tenantId") UUID tenantId,
            @Param("incomeCategoryId") UUID incomeCategoryId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query(value = """
            SELECT CAST(EXTRACT(ISOYEAR FROM t.transaction_date) AS integer) AS year,
                   CAST(EXTRACT(MONTH FROM t.transaction_date) AS integer) AS month,
                   SUM(t.amount) AS total
            FROM transactions t
            WHERE t.tenant_id = :tenantId
              AND t.category_id = :incomeCategoryId
              AND t.transaction_date >= :start
              AND t.transaction_date < :end
            GROUP BY 1, 2
            ORDER BY 1, 2
            """, nativeQuery = true)
    List<MonthlyTotalProjection> sumIncomeByMonth(
            @Param("tenantId") UUID tenantId,
            @Param("incomeCategoryId") UUID incomeCategoryId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query(value = """
            SELECT CAST(EXTRACT(ISOYEAR FROM t.transaction_date) AS integer) AS isoYear,
                   CAST(EXTRACT(WEEK FROM t.transaction_date) AS integer) AS isoWeek,
                   t.category_id AS categoryId,
                   SUM(t.amount) AS total
            FROM transactions t
            WHERE t.tenant_id = :tenantId
              AND t.category_id IS NOT NULL
              AND t.transaction_date >= :start
              AND t.transaction_date < :end
            GROUP BY 1, 2, t.category_id
            ORDER BY 1, 2
            """, nativeQuery = true)
    List<WeeklyCategorySpendProjection> sumByWeekAndCategory(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query("""
            SELECT YEAR(t.transactionDate) AS year,
                   MONTH(t.transactionDate) AS month,
                   SUM(t.amount) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.normalizedMerchant = :merchant
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY YEAR(t.transactionDate), MONTH(t.transactionDate)
            ORDER BY YEAR(t.transactionDate), MONTH(t.transactionDate)
            """)
    List<MonthlyTotalProjection> sumByMonthForMerchant(
            @Param("tenantId") UUID tenantId,
            @Param("merchant") String merchant,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    @Query("""
            SELECT COUNT(t) FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.normalizedMerchant = :merchant
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            """)
    long countByMerchant(
            @Param("tenantId") UUID tenantId,
            @Param("merchant") String merchant,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end
    );

    List<TransactionEntity> findByTenantIdAndNormalizedMerchantAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
            UUID tenantId,
            String normalizedMerchant,
            LocalDate start,
            LocalDate end,
            Pageable pageable
    );

    @Query("""
            SELECT t FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.normalizedMerchant = :merchant
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
              AND (
                t.transactionDate < :cursorDate
                OR (t.transactionDate = :cursorDate AND t.id < :cursorId)
              )
            ORDER BY t.transactionDate DESC, t.id DESC
            """)
    List<TransactionEntity> findPageFilteredByMerchantAfterCursor(
            @Param("tenantId") UUID tenantId,
            @Param("merchant") String merchant,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            @Param("cursorDate") LocalDate cursorDate,
            @Param("cursorId") UUID cursorId,
            Pageable pageable
    );

    List<TransactionEntity> findByTenantIdAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
            UUID tenantId,
            LocalDate start,
            LocalDate end,
            Pageable pageable
    );

    @Query("""
            SELECT t FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
              AND (
                t.transactionDate < :cursorDate
                OR (t.transactionDate = :cursorDate AND t.id < :cursorId)
              )
            ORDER BY t.transactionDate DESC, t.id DESC
            """)
    List<TransactionEntity> findPageInPeriodAfterCursor(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            @Param("cursorDate") LocalDate cursorDate,
            @Param("cursorId") UUID cursorId,
            Pageable pageable
    );

    List<TransactionEntity> findByTenantIdAndCategoryIdAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
            UUID tenantId,
            UUID categoryId,
            LocalDate start,
            LocalDate end,
            Pageable pageable
    );

    @Query("""
            SELECT t FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId = :categoryId
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
              AND (
                t.transactionDate < :cursorDate
                OR (t.transactionDate = :cursorDate AND t.id < :cursorId)
              )
            ORDER BY t.transactionDate DESC, t.id DESC
            """)
    List<TransactionEntity> findPageFilteredAfterCursor(
            @Param("tenantId") UUID tenantId,
            @Param("categoryId") UUID categoryId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            @Param("cursorDate") LocalDate cursorDate,
            @Param("cursorId") UUID cursorId,
            Pageable pageable
    );
}
