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
}
