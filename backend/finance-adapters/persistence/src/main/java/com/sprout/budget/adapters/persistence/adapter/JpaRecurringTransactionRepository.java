package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.RecurringTransactionJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.RecurringPersistenceMapper;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.tenant.TenantId;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

@Repository
public class JpaRecurringTransactionRepository implements RecurringTransactionRepository {

    private final RecurringTransactionJpaRepository jpaRepository;

    public JpaRecurringTransactionRepository(RecurringTransactionJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public RecurringTransaction save(RecurringTransaction recurring) {
        return RecurringPersistenceMapper.toDomain(
                jpaRepository.save(RecurringPersistenceMapper.toEntity(recurring))
        );
    }

    @Override
    public Optional<RecurringTransaction> findById(TenantId tenantId, RecurringId id) {
        return jpaRepository.findByTenantIdAndIdAndDeletedAtIsNull(tenantId.value(), id.value())
                .map(RecurringPersistenceMapper::toDomain);
    }

    @Override
    public List<RecurringTransaction> findActiveByTenant(TenantId tenantId) {
        return jpaRepository.findByTenantIdAndActiveTrueAndDeletedAtIsNullOrderByNameAsc(tenantId.value()).stream()
                .map(RecurringPersistenceMapper::toDomain)
                .toList();
    }

    @Override
    public List<RecurringTransaction> findAllByTenant(TenantId tenantId) {
        return jpaRepository.findByTenantIdAndDeletedAtIsNullOrderByNameAsc(tenantId.value()).stream()
                .map(RecurringPersistenceMapper::toDomain)
                .toList();
    }

    @Override
    public List<TenantId> findTenantIdsWithDue(LocalDate asOfDate) {
        return jpaRepository.findTenantIdsWithDue(asOfDate).stream()
                .map(TenantId::of)
                .toList();
    }

    @Override
    public List<RecurringTransaction> findDueForProcessing(LocalDate asOfDate, int limit) {
        return jpaRepository.findDueForProcessingSkipLocked(asOfDate, limit).stream()
                .map(RecurringPersistenceMapper::toDomain)
                .toList();
    }
}
