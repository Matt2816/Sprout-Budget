package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.RecurringOccurrenceEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

public interface RecurringOccurrenceJpaRepository extends JpaRepository<RecurringOccurrenceEntity, UUID> {

    Optional<RecurringOccurrenceEntity> findByTenantIdAndRecurringIdAndScheduledDate(
            UUID tenantId,
            UUID recurringId,
            LocalDate scheduledDate
    );
}
