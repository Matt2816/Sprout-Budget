package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.RecurringOccurrenceJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.RecurringPersistenceMapper;
import com.sprout.budget.domain.port.RecurringOccurrenceRepository;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringOccurrence;
import com.sprout.budget.domain.tenant.TenantId;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.Optional;

@Repository
public class JpaRecurringOccurrenceRepository implements RecurringOccurrenceRepository {

    private final RecurringOccurrenceJpaRepository jpaRepository;

    public JpaRecurringOccurrenceRepository(RecurringOccurrenceJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public RecurringOccurrence save(RecurringOccurrence occurrence) {
        return RecurringPersistenceMapper.toDomain(
                jpaRepository.save(RecurringPersistenceMapper.toEntity(occurrence))
        );
    }

    @Override
    public Optional<RecurringOccurrence> findByRecurringAndDate(
            TenantId tenantId,
            RecurringId recurringId,
            LocalDate scheduledDate
    ) {
        return jpaRepository.findByTenantIdAndRecurringIdAndScheduledDate(
                tenantId.value(),
                recurringId.value(),
                scheduledDate
        ).map(RecurringPersistenceMapper::toDomain);
    }
}
