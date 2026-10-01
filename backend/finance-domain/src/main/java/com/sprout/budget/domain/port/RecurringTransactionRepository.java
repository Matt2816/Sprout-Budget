package com.sprout.budget.domain.port;

import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.tenant.TenantId;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface RecurringTransactionRepository {

    RecurringTransaction save(RecurringTransaction recurring);

    Optional<RecurringTransaction> findById(TenantId tenantId, RecurringId id);

    List<RecurringTransaction> findActiveByTenant(TenantId tenantId);

    List<RecurringTransaction> findAllByTenant(TenantId tenantId);

    /**
     * Tenants with at least one active due rule as of {@code asOfDate}.
     * Implemented via a SECURITY DEFINER function so the scheduler can discover
     * work without a JWT tenant context under FORCE RLS.
     */
    List<TenantId> findTenantIdsWithDue(LocalDate asOfDate);

    List<RecurringTransaction> findDueForProcessing(LocalDate asOfDate, int limit);
}
