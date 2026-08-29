package com.sprout.budget.adapters.persistence.mapper;

import com.sprout.budget.adapters.persistence.entity.RecurringOccurrenceEntity;
import com.sprout.budget.adapters.persistence.entity.RecurringTransactionEntity;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.recurring.OccurrenceStatus;
import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringOccurrence;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.recurring.RecurringType;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.TransactionId;

public final class RecurringPersistenceMapper {

    private RecurringPersistenceMapper() {}

    public static RecurringTransaction toDomain(RecurringTransactionEntity entity) {
        return new RecurringTransaction(
                RecurringId.of(entity.getId()),
                TenantId.of(entity.getTenantId()),
                RecurringType.valueOf(entity.getType()),
                entity.getName(),
                entity.getAmount(),
                entity.getCurrency(),
                RecurringFrequency.valueOf(entity.getFrequency()),
                entity.getAnchorDate(),
                entity.getNextDueDate(),
                entity.getCategoryId() == null ? null : CategoryId.of(entity.getCategoryId()),
                entity.isActive(),
                entity.getDeletedAt(),
                entity.getCreatedAt(),
                entity.getUpdatedAt()
        );
    }

    public static RecurringTransactionEntity toEntity(RecurringTransaction recurring) {
        RecurringTransactionEntity entity = new RecurringTransactionEntity();
        entity.setId(recurring.id().value());
        entity.setTenantId(recurring.tenantId().value());
        entity.setType(recurring.type().name());
        entity.setName(recurring.name());
        entity.setAmount(recurring.amount());
        entity.setCurrency(recurring.currency());
        entity.setFrequency(recurring.frequency().name());
        entity.setAnchorDate(recurring.anchorDate());
        entity.setNextDueDate(recurring.nextDueDate());
        entity.setCategoryId(recurring.categoryId() == null ? null : recurring.categoryId().value());
        entity.setActive(recurring.active());
        entity.setDeletedAt(recurring.deletedAt());
        entity.setCreatedAt(recurring.createdAt());
        entity.setUpdatedAt(recurring.updatedAt());
        return entity;
    }

    public static RecurringOccurrence toDomain(RecurringOccurrenceEntity entity) {
        return new RecurringOccurrence(
                entity.getId(),
                TenantId.of(entity.getTenantId()),
                RecurringId.of(entity.getRecurringId()),
                entity.getScheduledDate(),
                entity.getTransactionId() == null ? null : TransactionId.of(entity.getTransactionId()),
                OccurrenceStatus.valueOf(entity.getStatus()),
                entity.getCreatedAt()
        );
    }

    public static RecurringOccurrenceEntity toEntity(RecurringOccurrence occurrence) {
        RecurringOccurrenceEntity entity = new RecurringOccurrenceEntity();
        entity.setId(occurrence.id());
        entity.setTenantId(occurrence.tenantId().value());
        entity.setRecurringId(occurrence.recurringId().value());
        entity.setScheduledDate(occurrence.scheduledDate());
        entity.setTransactionId(
                occurrence.transactionId() == null ? null : occurrence.transactionId().value()
        );
        entity.setStatus(occurrence.status().name());
        entity.setCreatedAt(occurrence.createdAt());
        return entity;
    }
}
