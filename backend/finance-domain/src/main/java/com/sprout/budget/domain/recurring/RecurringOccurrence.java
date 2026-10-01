package com.sprout.budget.domain.recurring;

import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.TransactionId;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Objects;
import java.util.UUID;

public final class RecurringOccurrence {

    private final UUID id;
    private final TenantId tenantId;
    private final RecurringId recurringId;
    private final LocalDate scheduledDate;
    private final TransactionId transactionId;
    private final OccurrenceStatus status;
    private final Instant createdAt;

    public RecurringOccurrence(
            UUID id,
            TenantId tenantId,
            RecurringId recurringId,
            LocalDate scheduledDate,
            TransactionId transactionId,
            OccurrenceStatus status,
            Instant createdAt
    ) {
        this.id = Objects.requireNonNull(id);
        this.tenantId = Objects.requireNonNull(tenantId);
        this.recurringId = Objects.requireNonNull(recurringId);
        this.scheduledDate = Objects.requireNonNull(scheduledDate);
        this.transactionId = transactionId;
        this.status = Objects.requireNonNull(status);
        this.createdAt = Objects.requireNonNull(createdAt);
    }

    public UUID id() {
        return id;
    }

    public TenantId tenantId() {
        return tenantId;
    }

    public RecurringId recurringId() {
        return recurringId;
    }

    public LocalDate scheduledDate() {
        return scheduledDate;
    }

    public TransactionId transactionId() {
        return transactionId;
    }

    public OccurrenceStatus status() {
        return status;
    }

    public Instant createdAt() {
        return createdAt;
    }
}
