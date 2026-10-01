package com.sprout.budget.domain.recurring;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.tenant.TenantId;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Objects;

public final class RecurringTransaction {

    private final RecurringId id;
    private final TenantId tenantId;
    private final RecurringType type;
    private final String name;
    private final BigDecimal amount;
    private final String currency;
    private final RecurringFrequency frequency;
    private final LocalDate anchorDate;
    private final LocalDate nextDueDate;
    private final CategoryId categoryId;
    private final boolean active;
    private final Instant deletedAt;
    private final Instant createdAt;
    private final Instant updatedAt;

    public RecurringTransaction(
            RecurringId id,
            TenantId tenantId,
            RecurringType type,
            String name,
            BigDecimal amount,
            String currency,
            RecurringFrequency frequency,
            LocalDate anchorDate,
            LocalDate nextDueDate,
            CategoryId categoryId,
            boolean active,
            Instant deletedAt,
            Instant createdAt,
            Instant updatedAt
    ) {
        this.id = Objects.requireNonNull(id);
        this.tenantId = Objects.requireNonNull(tenantId);
        this.type = Objects.requireNonNull(type);
        this.name = Objects.requireNonNull(name);
        this.amount = Objects.requireNonNull(amount);
        this.currency = Objects.requireNonNull(currency);
        this.frequency = Objects.requireNonNull(frequency);
        this.anchorDate = Objects.requireNonNull(anchorDate);
        this.nextDueDate = Objects.requireNonNull(nextDueDate);
        this.categoryId = categoryId;
        this.active = active;
        this.deletedAt = deletedAt;
        this.createdAt = Objects.requireNonNull(createdAt);
        this.updatedAt = Objects.requireNonNull(updatedAt);
    }

    public RecurringId id() {
        return id;
    }

    public TenantId tenantId() {
        return tenantId;
    }

    public RecurringType type() {
        return type;
    }

    public String name() {
        return name;
    }

    public BigDecimal amount() {
        return amount;
    }

    public String currency() {
        return currency;
    }

    public RecurringFrequency frequency() {
        return frequency;
    }

    public LocalDate anchorDate() {
        return anchorDate;
    }

    public LocalDate nextDueDate() {
        return nextDueDate;
    }

    public CategoryId categoryId() {
        return categoryId;
    }

    public boolean active() {
        return active;
    }

    public Instant deletedAt() {
        return deletedAt;
    }

    public Instant createdAt() {
        return createdAt;
    }

    public Instant updatedAt() {
        return updatedAt;
    }

    public boolean isDeleted() {
        return deletedAt != null;
    }

    public BigDecimal signedAmount() {
        return type == RecurringType.INCOME ? amount : amount.negate();
    }

    public RecurringTransaction withName(String newName) {
        return copyWith(newName, type, amount, currency, frequency, anchorDate, nextDueDate, categoryId, active, deletedAt);
    }

    public RecurringTransaction withType(RecurringType newType) {
        return copyWith(name, newType, amount, currency, frequency, anchorDate, nextDueDate, categoryId, active, deletedAt);
    }

    public RecurringTransaction withAmount(BigDecimal newAmount) {
        return copyWith(name, type, newAmount, currency, frequency, anchorDate, nextDueDate, categoryId, active, deletedAt);
    }

    public RecurringTransaction withCurrency(String newCurrency) {
        return copyWith(name, type, amount, newCurrency, frequency, anchorDate, nextDueDate, categoryId, active, deletedAt);
    }

    public RecurringTransaction withFrequency(RecurringFrequency newFrequency) {
        return copyWith(name, type, amount, currency, newFrequency, anchorDate, nextDueDate, categoryId, active, deletedAt);
    }

    public RecurringTransaction withAnchorDate(LocalDate newAnchorDate) {
        return copyWith(name, type, amount, currency, frequency, newAnchorDate, nextDueDate, categoryId, active, deletedAt);
    }

    public RecurringTransaction withNextDueDate(LocalDate newNextDueDate) {
        return copyWith(name, type, amount, currency, frequency, anchorDate, newNextDueDate, categoryId, active, deletedAt);
    }

    public RecurringTransaction withCategoryId(CategoryId newCategoryId) {
        return copyWith(name, type, amount, currency, frequency, anchorDate, nextDueDate, newCategoryId, active, deletedAt);
    }

    public RecurringTransaction withActive(boolean newActive) {
        return copyWith(name, type, amount, currency, frequency, anchorDate, nextDueDate, categoryId, newActive, deletedAt);
    }

    public RecurringTransaction withDeletedAt(Instant newDeletedAt) {
        return copyWith(name, type, amount, currency, frequency, anchorDate, nextDueDate, categoryId, active, newDeletedAt);
    }

    public RecurringTransaction withUpdatedAt(Instant newUpdatedAt) {
        return new RecurringTransaction(
                id,
                tenantId,
                type,
                name,
                amount,
                currency,
                frequency,
                anchorDate,
                nextDueDate,
                categoryId,
                active,
                deletedAt,
                createdAt,
                newUpdatedAt
        );
    }

    private RecurringTransaction copyWith(
            String newName,
            RecurringType newType,
            BigDecimal newAmount,
            String newCurrency,
            RecurringFrequency newFrequency,
            LocalDate newAnchorDate,
            LocalDate newNextDueDate,
            CategoryId newCategoryId,
            boolean newActive,
            Instant newDeletedAt
    ) {
        return new RecurringTransaction(
                id,
                tenantId,
                newType,
                newName,
                newAmount,
                newCurrency,
                newFrequency,
                newAnchorDate,
                newNextDueDate,
                newCategoryId,
                newActive,
                newDeletedAt,
                createdAt,
                updatedAt
        );
    }
}
