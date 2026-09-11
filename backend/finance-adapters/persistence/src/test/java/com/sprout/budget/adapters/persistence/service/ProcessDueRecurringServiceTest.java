package com.sprout.budget.adapters.persistence.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.adapters.persistence.tenant.TenantScope;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.result.ProcessDueRecurringResult;
import com.sprout.budget.application.usecase.ProcessDueRecurringUseCase;
import com.sprout.budget.domain.port.RecurringOccurrenceRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringOccurrence;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.recurring.RecurringType;
import com.sprout.budget.domain.tenant.TenantId;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.SimpleTransactionStatus;

class ProcessDueRecurringServiceTest {

    private static final TenantId TENANT_A = TenantId.parse("00000000-0000-0000-0000-00000000000a");
    private static final TenantId TENANT_B = TenantId.parse("00000000-0000-0000-0000-00000000000b");
    private static final Instant NOW = Instant.parse("2026-09-10T16:00:00Z");
    private static final LocalDate TODAY = LocalDate.of(2026, 9, 10);

    @Test
    void executeProcessesEachTenantUnderTenantScope() {
        FakeRecurringRepository repository = new FakeRecurringRepository();
        RecurringTransaction ruleA = sample(TENANT_A, "Rent A");
        RecurringTransaction ruleB = sample(TENANT_B, "Rent B");
        repository.store.put(ruleA.id(), ruleA);
        repository.store.put(ruleB.id(), ruleB);

        List<TenantId> scopesSeen = new ArrayList<>();
        ProcessDueRecurringUseCase processDue = new ProcessDueRecurringUseCase(
                repository,
                new EmptyOccurrenceRepository(),
                null,
                fixedClock()
        ) {
            @Override
            public OccurrenceCounts processRule(RecurringTransaction rule, LocalDate asOfDate) {
                scopesSeen.add(TenantScope.current().orElseThrow());
                repository.save(rule.withNextDueDate(LocalDate.of(2026, 10, 1)).withUpdatedAt(NOW));
                return new OccurrenceCounts(1, 0, 0);
            }
        };

        ProcessDueRecurringService service = new ProcessDueRecurringService(
                repository,
                processDue,
                passthroughTransactionManager()
        );

        ProcessDueRecurringResult result = service.execute(TODAY, 50);

        assertEquals(2, result.rulesProcessed());
        assertEquals(2, result.occurrencesCreated());
        assertEquals(List.of(TENANT_A, TENANT_B), scopesSeen);
        assertTrue(TenantScope.current().isEmpty());
    }

    private static RecurringTransaction sample(TenantId tenantId, String name) {
        return new RecurringTransaction(
                RecurringId.generate(),
                tenantId,
                RecurringType.EXPENSE,
                name,
                new BigDecimal("100.00"),
                "CAD",
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 9, 1),
                LocalDate.of(2026, 9, 1),
                null,
                true,
                null,
                NOW,
                NOW
        );
    }

    private static ClockPort fixedClock() {
        return new ClockPort() {
            @Override
            public Instant now() {
                return NOW;
            }

            @Override
            public LocalDate today() {
                return TODAY;
            }
        };
    }

    private static PlatformTransactionManager passthroughTransactionManager() {
        return new PlatformTransactionManager() {
            @Override
            public org.springframework.transaction.TransactionStatus getTransaction(
                    TransactionDefinition definition
            ) {
                return new SimpleTransactionStatus();
            }

            @Override
            public void commit(org.springframework.transaction.TransactionStatus status) {}

            @Override
            public void rollback(org.springframework.transaction.TransactionStatus status) {}
        };
    }

    private static final class FakeRecurringRepository implements RecurringTransactionRepository {
        private final Map<RecurringId, RecurringTransaction> store = new HashMap<>();

        @Override
        public RecurringTransaction save(RecurringTransaction recurring) {
            store.put(recurring.id(), recurring);
            return recurring;
        }

        @Override
        public Optional<RecurringTransaction> findById(TenantId tenantId, RecurringId id) {
            return Optional.ofNullable(store.get(id)).filter(r -> r.tenantId().equals(tenantId));
        }

        @Override
        public List<RecurringTransaction> findActiveByTenant(TenantId tenantId) {
            return store.values().stream()
                    .filter(r -> r.tenantId().equals(tenantId) && r.active())
                    .toList();
        }

        @Override
        public List<RecurringTransaction> findAllByTenant(TenantId tenantId) {
            return store.values().stream().filter(r -> r.tenantId().equals(tenantId)).toList();
        }

        @Override
        public List<TenantId> findTenantIdsWithDue(LocalDate asOfDate) {
            return store.values().stream()
                    .filter(RecurringTransaction::active)
                    .filter(r -> !r.nextDueDate().isAfter(asOfDate))
                    .map(RecurringTransaction::tenantId)
                    .distinct()
                    .sorted((a, b) -> a.value().compareTo(b.value()))
                    .toList();
        }

        @Override
        public List<RecurringTransaction> findDueForProcessing(LocalDate asOfDate, int limit) {
            // Mimic RLS: only see the scoped tenant's rows.
            AtomicReference<TenantId> scoped = new AtomicReference<>(TenantScope.current().orElse(null));
            TenantId tenantId = scoped.get();
            if (tenantId == null) {
                return List.of();
            }
            return store.values().stream()
                    .filter(r -> r.tenantId().equals(tenantId))
                    .filter(RecurringTransaction::active)
                    .filter(r -> !r.nextDueDate().isAfter(asOfDate))
                    .limit(limit)
                    .toList();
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
