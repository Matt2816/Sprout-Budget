package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.RecurringTransactionEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface RecurringTransactionJpaRepository extends JpaRepository<RecurringTransactionEntity, UUID> {

    Optional<RecurringTransactionEntity> findByTenantIdAndIdAndDeletedAtIsNull(UUID tenantId, UUID id);

    List<RecurringTransactionEntity> findByTenantIdAndDeletedAtIsNullOrderByNameAsc(UUID tenantId);

    List<RecurringTransactionEntity> findByTenantIdAndActiveTrueAndDeletedAtIsNullOrderByNameAsc(UUID tenantId);

    @Query(value = """
            SELECT tenant_id
            FROM list_tenants_with_due_recurring(:asOfDate)
            """, nativeQuery = true)
    List<UUID> findTenantIdsWithDue(@Param("asOfDate") LocalDate asOfDate);

    @Query(value = """
            SELECT *
            FROM recurring_transactions
            WHERE deleted_at IS NULL
              AND is_active = true
              AND next_due_date <= :asOfDate
            ORDER BY next_due_date ASC, id ASC
            LIMIT :limit
            FOR UPDATE SKIP LOCKED
            """, nativeQuery = true)
    List<RecurringTransactionEntity> findDueForProcessingSkipLocked(
            @Param("asOfDate") LocalDate asOfDate,
            @Param("limit") int limit
    );
}
