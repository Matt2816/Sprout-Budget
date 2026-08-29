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

    List<RecurringTransaction> findDueForProcessing(LocalDate asOfDate, int limit);
}
