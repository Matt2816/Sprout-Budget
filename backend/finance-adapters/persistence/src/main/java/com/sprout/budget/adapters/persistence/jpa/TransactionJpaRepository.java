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

    Optional<TransactionEntity> findByTenantIdAndDedupeFingerprint(UUID tenantId, String dedupeFingerprint);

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
            SELECT t.normalizedMerchant AS merchant, SUM(ABS(t.amount)) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.amount < 0
              AND t.transactionDate >= :start
              AND t.transactionDate < :end
            GROUP BY t.normalizedMerchant
            ORDER BY SUM(ABS(t.amount)) DESC
            """)
    List<MerchantSpendProjection> sumByMerchant(
            @Param("tenantId") UUID tenantId,
            @Param("start") LocalDate start,
            @Param("end") LocalDate end,
            Pageable pageable
    );

    @Query("""
            SELECT YEAR(t.transactionDate) AS year,
                   MONTH(t.transactionDate) AS month,
                   t.categoryId AS categoryId,
                   SUM(ABS(t.amount)) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.amount < 0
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
                   SUM(ABS(t.amount)) AS total
            FROM TransactionEntity t
            WHERE t.tenantId = :tenantId
              AND t.categoryId = :categoryId
              AND t.amount < 0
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
