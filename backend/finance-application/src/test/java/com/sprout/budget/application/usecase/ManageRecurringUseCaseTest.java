package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.CreateRecurringCommand;
import com.sprout.budget.application.command.UpdateRecurringCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.RecurringOccurrenceRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringOccurrence;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.recurring.RecurringType;
import com.sprout.budget.domain.tenant.TenantId;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ManageRecurringUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final Instant NOW = Instant.parse("2026-07-15T12:00:00Z");
    private static final LocalDate TODAY = LocalDate.of(2026, 7, 15);

    @Test
    void deleteSoftDeletesWithoutRemovingHistoricalTransactions() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        RecurringTransaction existing = sampleRecurring(true);
        recurringRepository.store.put(existing.id(), existing);

        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                noopProcessDue()
        );

        assertTrue(useCase.delete(existing.id().value().toString()));
        RecurringTransaction deleted = recurringRepository.lastSaved;
        assertNotNull(deleted.deletedAt());
        assertFalse(deleted.active());
    }

    @Test
    void deleteProcessesDueOccurrencesBeforeSoftDeleting() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        RecurringTransaction existing = sampleRecurring(true);
        recurringRepository.store.put(existing.id(), existing);
        LocalDate[] processedAsOf = new LocalDate[1];

        ProcessDueRecurringUseCase processDue = new ProcessDueRecurringUseCase(
                recurringRepository,
                new EmptyOccurrenceRepository(),
                null,
                fixedClock()
        ) {
            @Override
            public OccurrenceCounts processRule(RecurringTransaction rule, LocalDate asOfDate) {
                processedAsOf[0] = asOfDate;
                recurringRepository.save(rule.withNextDueDate(LocalDate.of(2026, 8, 1)));
                return OccurrenceCounts.empty();
            }
        };

        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                processDue
        );

        assertTrue(useCase.delete(existing.id().value().toString()));
        assertEquals(TODAY, processedAsOf[0]);
        assertEquals(LocalDate.of(2026, 8, 1), recurringRepository.lastSaved.nextDueDate());
        assertNotNull(recurringRepository.lastSaved.deletedAt());
        assertFalse(recurringRepository.lastSaved.active());
    }

    @Test
    void resumeSetsNextDueToFirstOccurrenceOnOrAfterToday() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        RecurringTransaction paused = sampleRecurring(false)
                .withNextDueDate(LocalDate.of(2026, 5, 1));
        recurringRepository.store.put(paused.id(), paused);

        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                noopProcessDue()
        );

        RecurringTransaction resumed = useCase.setActive(paused.id().value().toString(), true).orElseThrow();
        assertTrue(resumed.active());
        assertEquals(LocalDate.of(2026, 8, 1), resumed.nextDueDate());
    }

    @Test
    void resumeDoesNotMoveAnAlreadyProcessedNextDueDateBackward() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        RecurringTransaction paused = sampleRecurring(false)
                .withNextDueDate(LocalDate.of(2026, 9, 1));
        recurringRepository.store.put(paused.id(), paused);

        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                noopProcessDue()
        );

        RecurringTransaction resumed = useCase.setActive(paused.id().value().toString(), true).orElseThrow();
        assertTrue(resumed.active());
        assertEquals(LocalDate.of(2026, 9, 1), resumed.nextDueDate());
    }

    @Test
    void createPersistsResolvedCurrency() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                noopProcessDue()
        );

        RecurringTransaction created = useCase.create(new CreateRecurringCommand(
                RecurringType.INCOME,
                "Paycheck",
                new BigDecimal("3200.00"),
                null,
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 8, 1),
                null,
                true
        ));

        assertEquals("CAD", created.currency());
        assertEquals(RecurringType.INCOME, created.type());
    }

    @Test
    void createWithBackloadSetsNextDueAndProcessesCatchUp() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        LocalDate[] processedAsOf = new LocalDate[1];
        RecurringTransaction[] processedRule = new RecurringTransaction[1];

        ProcessDueRecurringUseCase processDue = new ProcessDueRecurringUseCase(
                recurringRepository,
                new EmptyOccurrenceRepository(),
                null,
                fixedClock()
        ) {
            @Override
            public OccurrenceCounts processRule(RecurringTransaction rule, LocalDate asOfDate) {
                processedAsOf[0] = asOfDate;
                processedRule[0] = rule;
                RecurringTransaction advanced = rule.withNextDueDate(LocalDate.of(2026, 8, 1));
                recurringRepository.save(advanced);
                return OccurrenceCounts.empty();
            }
        };

        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                processDue
        );

        RecurringTransaction created = useCase.create(new CreateRecurringCommand(
                RecurringType.EXPENSE,
                "Rent",
                new BigDecimal("1450.00"),
                null,
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 8, 1),
                null,
                true,
                LocalDate.of(2026, 5, 1)
        ));

        assertEquals(LocalDate.of(2026, 8, 1), created.anchorDate());
        assertEquals(LocalDate.of(2026, 8, 1), created.nextDueDate());
        assertEquals(TODAY, processedAsOf[0]);
        assertEquals(LocalDate.of(2026, 5, 1), processedRule[0].nextDueDate());
    }

    @Test
    void updateWithBackloadProcessesFromRequestedStart() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        RecurringTransaction existing = sampleRecurring(true)
                .withAnchorDate(LocalDate.of(2026, 8, 1))
                .withNextDueDate(LocalDate.of(2026, 8, 1));
        recurringRepository.store.put(existing.id(), existing);
        LocalDate[] processedNextDue = new LocalDate[1];

        ProcessDueRecurringUseCase processDue = new ProcessDueRecurringUseCase(
                recurringRepository,
                new EmptyOccurrenceRepository(),
                null,
                fixedClock()
        ) {
            @Override
            public OccurrenceCounts processRule(RecurringTransaction rule, LocalDate asOfDate) {
                processedNextDue[0] = rule.nextDueDate();
                recurringRepository.save(rule.withNextDueDate(LocalDate.of(2026, 8, 1)));
                return OccurrenceCounts.empty();
            }
        };

        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                processDue
        );

        RecurringTransaction updated = useCase.update(
                existing.id().value().toString(),
                new UpdateRecurringCommand(
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        null,
                        LocalDate.of(2026, 6, 1)
                )
        ).orElseThrow();

        assertEquals(LocalDate.of(2026, 6, 1), processedNextDue[0]);
        assertEquals(LocalDate.of(2026, 8, 1), updated.nextDueDate());
    }

    @Test
    void backloadLoopsUntilCaughtUpBeyondSingleBatchCap() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        int[] processCalls = {0};

        ProcessDueRecurringUseCase processDue = new ProcessDueRecurringUseCase(
                recurringRepository,
                new EmptyOccurrenceRepository(),
                null,
                fixedClock()
        ) {
            @Override
            public OccurrenceCounts processRule(RecurringTransaction rule, LocalDate asOfDate) {
                processCalls[0]++;
                LocalDate next = rule.nextDueDate().plusMonths(2);
                if (next.isBefore(LocalDate.of(2026, 8, 1))) {
                    // Still behind "today" (Jul 15) after first batch — forces a second loop.
                    recurringRepository.save(rule.withNextDueDate(LocalDate.of(2026, 6, 1)));
                } else {
                    recurringRepository.save(rule.withNextDueDate(LocalDate.of(2026, 8, 1)));
                }
                return OccurrenceCounts.empty();
            }
        };

        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                processDue
        );

        RecurringTransaction created = useCase.create(new CreateRecurringCommand(
                RecurringType.EXPENSE,
                "Rent",
                new BigDecimal("1450.00"),
                null,
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 8, 1),
                null,
                false,
                LocalDate.of(2026, 1, 1)
        ));

        assertTrue(processCalls[0] >= 2);
        assertFalse(created.active());
        assertEquals(LocalDate.of(2026, 8, 1), created.nextDueDate());
    }

    @Test
    void createRejectsNextDateInThePast() {
        ManageRecurringUseCase useCase = new ManageRecurringUseCase(
                () -> TENANT,
                new CapturingRecurringRepository(),
                new EmptyCategoryRepository(),
                new CurrencyResolver(() -> "CAD"),
                fixedClock(),
                noopProcessDue()
        );

        try {
            useCase.create(new CreateRecurringCommand(
                    RecurringType.INCOME,
                    "Paycheck",
                    new BigDecimal("3200.00"),
                    null,
                    RecurringFrequency.MONTHLY,
                    LocalDate.of(2026, 6, 1),
                    null,
                    true
            ));
            throw new AssertionError("expected IllegalArgumentException");
        } catch (IllegalArgumentException ex) {
            assertTrue(ex.getMessage().contains("Next date"));
        }
    }

    private static RecurringTransaction sampleRecurring(boolean active) {
        return new RecurringTransaction(
                RecurringId.generate(),
                TENANT,
                RecurringType.EXPENSE,
                "Rent",
                new BigDecimal("1450.00"),
                "CAD",
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 7, 1),
                LocalDate.of(2026, 7, 1),
                null,
                active,
                null,
                NOW,
                NOW
        );
    }

    private static ClockPort fixedClock() {
        return new ClockPort() {
            @Override
            public LocalDate today() {
                return TODAY;
            }

            @Override
            public Instant now() {
                return NOW;
            }
        };
    }

    private static ProcessDueRecurringUseCase noopProcessDue() {
        return new ProcessDueRecurringUseCase(
                new CapturingRecurringRepository(),
                new EmptyOccurrenceRepository(),
                null,
                fixedClock()
        ) {
            @Override
            public OccurrenceCounts processRule(RecurringTransaction rule, LocalDate asOfDate) {
                return OccurrenceCounts.empty();
            }
        };
    }

    private static final class CapturingRecurringRepository implements RecurringTransactionRepository {
        private final Map<RecurringId, RecurringTransaction> store = new HashMap<>();
        private RecurringTransaction lastSaved;

        @Override
        public RecurringTransaction save(RecurringTransaction recurring) {
            store.put(recurring.id(), recurring);
            lastSaved = recurring;
            return recurring;
        }

        @Override
        public Optional<RecurringTransaction> findById(TenantId tenantId, RecurringId id) {
            return Optional.ofNullable(store.get(id));
        }

        @Override
        public List<RecurringTransaction> findActiveByTenant(TenantId tenantId) {
            return store.values().stream().filter(RecurringTransaction::active).toList();
        }

        @Override
        public List<RecurringTransaction> findAllByTenant(TenantId tenantId) {
            return new ArrayList<>(store.values());
        }

        @Override
        public List<TenantId> findTenantIdsWithDue(LocalDate asOfDate) {
            return List.of();
        }

        @Override
        public List<RecurringTransaction> findDueForProcessing(LocalDate asOfDate, int limit) {
            return List.of();
        }
    }

    private static final class EmptyCategoryRepository implements CategoryRepository {
        @Override
        public List<Category> findByTenant(TenantId tenantId) {
            return List.of();
        }

        @Override
        public Optional<Category> findById(TenantId tenantId, CategoryId categoryId) {
            return Optional.empty();
        }

        @Override
        public Optional<Category> findBySlug(TenantId tenantId, String slug) {
            return Optional.empty();
        }

        @Override
        public Optional<Category> findByNameIgnoreCase(TenantId tenantId, String name) {
            return Optional.empty();
        }

        @Override
        public Category save(Category category) {
            return category;
        }

        @Override
        public boolean delete(TenantId tenantId, CategoryId categoryId) {
            return false;
        }
    }

    private static final class EmptyOccurrenceRepository implements RecurringOccurrenceRepository {
        @Override
        public RecurringOccurrence save(RecurringOccurrence occurrence) {
            return occurrence;
        }

        @Override
        public Optional<RecurringOccurrence> findByRecurringAndDate(
                TenantId tenantId,
                RecurringId recurringId,
                LocalDate scheduledDate
        ) {
            return Optional.empty();
        }
    }
}
