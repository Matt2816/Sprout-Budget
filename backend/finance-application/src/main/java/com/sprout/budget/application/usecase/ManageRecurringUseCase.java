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
        LocalDate today = clock.today();
        LocalDate nextDueDate = nextDate;
        if (command.backloadFrom() != null) {
            validateBackloadFrom(command.backloadFrom(), today);
            nextDueDate = RecurrenceSchedule.firstOccurrenceOnOrAfter(
                    nextDate,
                    command.frequency(),
                    nextDate,
                    command.backloadFrom()
            );
        }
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
                nextDueDate,
                categoryId,
                command.active(),
                null,
                now,
                now
        );

        RecurringTransaction saved = recurringRepository.save(recurring);
        log.info("Recurring created tenant={} recurringId={} name={}", tenantId, saved.id().value(), saved.name());
        if (command.backloadFrom() != null) {
            return applyBackload(saved, command.active());
        }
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
        LocalDate today = clock.today();
        if (command.nextDate() != null) {
            if (command.nextDate().isBefore(today)) {
                throw new IllegalArgumentException("Next date must be today or in the future");
            }
            updated = updated.withAnchorDate(command.nextDate())
                    .withNextDueDate(command.nextDate());
        }
        if (command.active() != null && command.active() != existing.active()) {
            updated = applyActiveChange(updated, command.active());
        }
        if (command.backloadFrom() != null) {
            validateBackloadFrom(command.backloadFrom(), today);
            // Prefer nextDate when provided; otherwise walk from the schedule anchor so a
            // frequency change does not use a nextDue that may be off the new phase.
            LocalDate scheduleReference = command.nextDate() != null
                    ? command.nextDate()
                    : updated.anchorDate();
            LocalDate nextDue = RecurrenceSchedule.firstOccurrenceOnOrAfter(
                    scheduleReference,
                    updated.frequency(),
                    updated.anchorDate(),
                    command.backloadFrom()
            );
            updated = updated.withNextDueDate(nextDue);
        }

        updated = updated.withUpdatedAt(clock.now());
        RecurringTransaction saved = recurringRepository.save(updated);
        log.info("Recurring updated tenant={} recurringId={}", tenantId, id.value());
        if (command.backloadFrom() != null) {
            boolean activeAfterUpdate = command.active() != null ? command.active() : saved.active();
            return Optional.of(applyBackload(saved, activeAfterUpdate));
        }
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

    private RecurringTransaction applyBackload(RecurringTransaction saved, boolean keepActive) {
        LocalDate today = clock.today();
        // Explicit backload must finish in this request. processRule caps at MAX_CATCHUP_PER_RULE,
        // so loop until nextDue is after today — otherwise an inactive rule would strand the rest.
        RecurringTransaction current = saved.active() ? saved : saved.withActive(true);
        int batches = 0;
        while (batches++ < 100 && !current.nextDueDate().isAfter(today)) {
            processDueRecurringUseCase.processRule(current, today);
            RecurringTransaction refreshed = recurringRepository.findById(saved.tenantId(), saved.id())
                    .orElse(current);
            if (!refreshed.nextDueDate().isAfter(current.nextDueDate())) {
                log.warn(
                        "Recurring backload stalled tenant={} recurringId={} nextDue={}",
                        refreshed.tenantId(),
                        refreshed.id().value(),
                        refreshed.nextDueDate()
                );
                current = refreshed;
                break;
            }
            current = refreshed.active() ? refreshed : refreshed.withActive(true);
        }
        if (!keepActive && current.active()) {
            current = current.withActive(false).withUpdatedAt(clock.now());
            current = recurringRepository.save(current);
        } else if (keepActive != current.active()) {
            current = current.withActive(keepActive).withUpdatedAt(clock.now());
            current = recurringRepository.save(current);
        }
        log.info(
                "Recurring backload complete tenant={} recurringId={} nextDue={} batches={}",
                current.tenantId(),
                current.id().value(),
                current.nextDueDate(),
                batches
        );
        return current;
    }

    private static void validateBackloadFrom(LocalDate backloadFrom, LocalDate today) {
        if (backloadFrom.isAfter(today)) {
            throw new IllegalArgumentException("Backload start date must be today or earlier");
        }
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
        if (command.nextDate().isBefore(clock.today())) {
            throw new IllegalArgumentException("Next date must be today or in the future");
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
