package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.CreateRecurringCommand;
import com.sprout.budget.application.command.UpdateRecurringCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.service.RecurrenceSchedule;
import com.sprout.budget.domain.tenant.TenantId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Optional;

public class ManageRecurringUseCase {

    private static final Logger log = LoggerFactory.getLogger(ManageRecurringUseCase.class);

    private final TenantContextPort tenantContext;
    private final RecurringTransactionRepository recurringRepository;
    private final CategoryRepository categoryRepository;
    private final CurrencyResolver currencyResolver;
    private final ClockPort clock;
    private final ProcessDueRecurringUseCase processDueRecurringUseCase;

    public ManageRecurringUseCase(
            TenantContextPort tenantContext,
            RecurringTransactionRepository recurringRepository,
            CategoryRepository categoryRepository,
            CurrencyResolver currencyResolver,
            ClockPort clock,
            ProcessDueRecurringUseCase processDueRecurringUseCase
    ) {
        this.tenantContext = tenantContext;
        this.recurringRepository = recurringRepository;
        this.categoryRepository = categoryRepository;
        this.currencyResolver = currencyResolver;
        this.clock = clock;
        this.processDueRecurringUseCase = processDueRecurringUseCase;
    }

    public RecurringTransaction create(CreateRecurringCommand command) {
        TenantId tenantId = tenantContext.currentTenantId();
        validateCreate(command, tenantId);

        String currency = currencyResolver.resolve(command.currency());
        CategoryId categoryId = resolveCategoryId(tenantId, command.categoryId());
        LocalDate nextDate = command.nextDate();
        Instant now = clock.now();

        RecurringTransaction recurring = new RecurringTransaction(
                RecurringId.generate(),
                tenantId,
                command.type(),
                command.name().trim(),
                command.amount(),
                currency,
                command.frequency(),
                nextDate,
                nextDate,
                categoryId,
                command.active(),
                null,
                now,
                now
        );

        RecurringTransaction saved = recurringRepository.save(recurring);
        log.info("Recurring created tenant={} recurringId={} name={}", tenantId, saved.id().value(), saved.name());
        return saved;
    }

    public Optional<RecurringTransaction> get(String recurringId) {
        return recurringRepository.findById(
                tenantContext.currentTenantId(),
                RecurringId.parse(recurringId)
        );
    }

    public Optional<RecurringTransaction> update(String recurringId, UpdateRecurringCommand command) {
        TenantId tenantId = tenantContext.currentTenantId();
        RecurringId id = RecurringId.parse(recurringId);
        Optional<RecurringTransaction> existingOpt = recurringRepository.findById(tenantId, id);
        if (existingOpt.isEmpty()) {
            return Optional.empty();
        }

        RecurringTransaction existing = existingOpt.get();
        RecurringTransaction updated = existing;

        if (command.type() != null) {
            updated = updated.withType(command.type());
        }
        if (command.name() != null && !command.name().isBlank()) {
            updated = updated.withName(command.name().trim());
        }
        if (command.amount() != null) {
            if (command.amount().compareTo(BigDecimal.ZERO) <= 0) {
                throw new IllegalArgumentException("Amount must be greater than zero");
            }
            updated = updated.withAmount(command.amount());
        }
        if (command.currency() != null && !command.currency().isBlank()) {
            updated = updated.withCurrency(currencyResolver.resolve(command.currency()));
        }
        if (command.frequency() != null) {
            updated = updated.withFrequency(command.frequency());
        }
        if (command.categoryId() != null) {
            updated = updated.withCategoryId(resolveCategoryId(tenantId, command.categoryId()));
        }
        if (command.nextDate() != null) {
            LocalDate today = clock.today();
            if (command.nextDate().isBefore(today)) {
                throw new IllegalArgumentException("Next date must be today or in the future");
            }
            updated = updated.withAnchorDate(command.nextDate())
                    .withNextDueDate(command.nextDate());
        }
        if (command.active() != null && command.active() != existing.active()) {
            updated = applyActiveChange(updated, command.active());
        }

        updated = updated.withUpdatedAt(clock.now());
        RecurringTransaction saved = recurringRepository.save(updated);
        log.info("Recurring updated tenant={} recurringId={}", tenantId, id.value());
        return Optional.of(saved);
    }

    public Optional<RecurringTransaction> setActive(String recurringId, boolean active) {
        TenantId tenantId = tenantContext.currentTenantId();
        RecurringId id = RecurringId.parse(recurringId);
        Optional<RecurringTransaction> existingOpt = recurringRepository.findById(tenantId, id);
        if (existingOpt.isEmpty()) {
            return Optional.empty();
        }

        RecurringTransaction existing = existingOpt.get();
        if (existing.active() == active) {
            return Optional.of(existing);
        }

        RecurringTransaction updated = applyActiveChange(existing, active).withUpdatedAt(clock.now());
        RecurringTransaction saved = recurringRepository.save(updated);
        log.info("Recurring active={} tenant={} recurringId={}", active, tenantId, id.value());
        return Optional.of(saved);
    }

    public boolean delete(String recurringId) {
        TenantId tenantId = tenantContext.currentTenantId();
        RecurringId id = RecurringId.parse(recurringId);
        Optional<RecurringTransaction> existingOpt = recurringRepository.findById(tenantId, id);
        if (existingOpt.isEmpty()) {
            return false;
        }

        Instant now = clock.now();
        RecurringTransaction deleted = applyActiveChange(existingOpt.get(), false)
                .withDeletedAt(now)
                .withUpdatedAt(now);
        recurringRepository.save(deleted);
        log.info("Recurring soft-deleted tenant={} recurringId={}", tenantId, id.value());
        return true;
    }

    private RecurringTransaction applyActiveChange(RecurringTransaction recurring, boolean active) {
        if (active) {
            LocalDate resumeDate = clock.today();
            LocalDate nextDue = RecurrenceSchedule.firstOnOrAfter(
                    recurring.anchorDate(),
                    recurring.frequency(),
                    resumeDate
            );
            if (recurring.nextDueDate().isAfter(nextDue)) {
                nextDue = recurring.nextDueDate();
            }
            return recurring.withActive(true).withNextDueDate(nextDue);
        }

        processDueRecurringUseCase.processRule(recurring, clock.today());
        RecurringTransaction refreshed = recurringRepository.findById(recurring.tenantId(), recurring.id())
                .orElse(recurring);
        return refreshed.withActive(false);
    }

    private void validateCreate(CreateRecurringCommand command, TenantId tenantId) {
        if (command.name() == null || command.name().isBlank()) {
            throw new IllegalArgumentException("Name is required");
        }
        if (command.amount() == null || command.amount().compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Amount must be greater than zero");
        }
        if (command.frequency() == null) {
            throw new IllegalArgumentException("Frequency is required");
        }
        if (command.type() == null) {
            throw new IllegalArgumentException("Type is required");
        }
        if (command.nextDate() == null) {
            throw new IllegalArgumentException("Next date is required");
        }
        resolveCategoryId(tenantId, command.categoryId());
    }

    private CategoryId resolveCategoryId(TenantId tenantId, String categoryId) {
        if (categoryId == null || categoryId.isBlank()) {
            return null;
        }
        CategoryId id = CategoryId.parse(categoryId);
        Optional<Category> category = categoryRepository.findById(tenantId, id);
        if (category.isEmpty()) {
            throw new IllegalArgumentException("Category not found: " + categoryId);
        }
        return id;
    }
}
