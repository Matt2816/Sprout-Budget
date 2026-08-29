package com.sprout.budget.domain.port;

import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringOccurrence;
import com.sprout.budget.domain.tenant.TenantId;

import java.time.LocalDate;
import java.util.Optional;

public interface RecurringOccurrenceRepository {

    RecurringOccurrence save(RecurringOccurrence occurrence);

    Optional<RecurringOccurrence> findByRecurringAndDate(
            TenantId tenantId,
            RecurringId recurringId,
            LocalDate scheduledDate
    );
}
