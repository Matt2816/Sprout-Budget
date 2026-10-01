package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.result.IngestTransactionResult;
import com.sprout.budget.domain.port.RecurringOccurrenceRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.OccurrenceStatus;
import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringOccurrence;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.recurring.RecurringType;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.TransactionSource;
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

class ProcessDueRecurringUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;
    private static final Instant NOW = Instant.parse("2026-09-10T16:00:00Z");
    private static final LocalDate TODAY = LocalDate.of(2026, 9, 10);

    @Test
    void processRuleBackfillsMissedDatesAndAdvancesNextDue() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        CapturingOccurrenceRepository occurrenceRepository = new CapturingOccurrenceRepository();
        CapturingIngest ingest = new CapturingIngest();

        RecurringId id = RecurringId.generate();
        RecurringTransaction rent = new RecurringTransaction(
                id,
                TENANT,
                RecurringType.EXPENSE,
                "Rent",
                new BigDecimal("1600.00"),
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
        recurringRepository.store.put(id, rent);

        ProcessDueRecurringUseCase useCase = new ProcessDueRecurringUseCase(
                recurringRepository,
                occurrenceRepository,
                ingest,
                fixedClock()
        );

        ProcessDueRecurringUseCase.OccurrenceCounts counts = useCase.processRule(rent, TODAY);

        assertEquals(1, counts.created());
        assertEquals(1, ingest.commands.size());
        assertEquals(LocalDate.of(2026, 9, 1), ingest.commands.getFirst().transactionDate());
        assertEquals("Rent", ingest.commands.getFirst().merchant());
        assertEquals(null, ingest.commands.getFirst().description());
        assertEquals(LocalDate.of(2026, 10, 1), recurringRepository.store.get(id).nextDueDate());
        assertEquals(1, occurrenceRepository.saved.size());
        assertEquals(OccurrenceStatus.CREATED, occurrenceRepository.saved.getFirst().status());
    }

    @Test
    void processRuleBackfillsMultipleBiWeeklyMisses() {
        CapturingRecurringRepository recurringRepository = new CapturingRecurringRepository();
        CapturingOccurrenceRepository occurrenceRepository = new CapturingOccurrenceRepository();
        CapturingIngest ingest = new CapturingIngest();

        RecurringId id = RecurringId.generate();
        LocalDate anchor = LocalDate.of(2026, 8, 6);
        RecurringTransaction payroll = new RecurringTransaction(
                id,
                TENANT,
                RecurringType.INCOME,
                "Payroll",
                new BigDecimal("2431.23"),
                "CAD",
                RecurringFrequency.BI_WEEKLY,
                anchor,
                anchor,
                null,
                true,
                null,
                NOW,
                NOW
        );
        recurringRepository.store.put(id, payroll);

        ProcessDueRecurringUseCase useCase = new ProcessDueRecurringUseCase(
                recurringRepository,
                occurrenceRepository,
                ingest,
                fixedClock()
        );

        // Aug 6, Aug 20, Sep 3 are all <= Sep 10
        ProcessDueRecurringUseCase.OccurrenceCounts counts = useCase.processRule(payroll, TODAY);

        assertEquals(3, counts.created());
        assertEquals(3, ingest.commands.size());
        assertEquals(
                List.of(
                        LocalDate.of(2026, 8, 6),
                        LocalDate.of(2026, 8, 20),
                        LocalDate.of(2026, 9, 3)
                ),
                ingest.commands.stream().map(IngestTransactionCommand::transactionDate).toList()
        );
        assertEquals(LocalDate.of(2026, 9, 17), recurringRepository.store.get(id).nextDueDate());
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

    private static final class CapturingIngest extends IngestTransactionsUseCase {
        private final List<IngestTransactionCommand> commands = new ArrayList<>();

        CapturingIngest() {
            super(
                    () -> TENANT,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    new CurrencyResolver(() -> "CAD")
            );
        }

        @Override
        public IngestTransactionResult ingestForTenant(TenantId tenantId, IngestTransactionCommand command) {
            commands.add(command);
            Transaction tx = Transaction.builder()
                    .id(TransactionId.generate())
                    .tenantId(tenantId)
                    .amount(Money.cad(command.amount()))
                    .merchant(MerchantName.of(command.merchant(), command.merchant()))
                    .transactionDate(command.transactionDate())
                    .source(TransactionSource.RECURRING)
                    .confidenceLevel(ConfidenceLevel.HIGH)
                    .dedupeFingerprint(DedupeFingerprint.external(command.externalId()))
                    .externalId(command.externalId())
                    .createdAt(NOW)
                    .updatedAt(NOW)
                    .build();
            return IngestTransactionResult.created(tx);
        }
    }

    private static final class CapturingRecurringRepository implements RecurringTransactionRepository {
        private final Map<RecurringId, RecurringTransaction> store = new HashMap<>();

        @Override
        public RecurringTransaction save(RecurringTransaction recurring) {
            store.put(recurring.id(), recurring);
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
            return store.values().stream()
                    .filter(RecurringTransaction::active)
                    .filter(r -> !r.nextDueDate().isAfter(asOfDate))
                    .map(RecurringTransaction::tenantId)
                    .distinct()
                    .toList();
        }

        @Override
        public List<RecurringTransaction> findDueForProcessing(LocalDate asOfDate, int limit) {
            return store.values().stream()
                    .filter(RecurringTransaction::active)
                    .filter(r -> !r.nextDueDate().isAfter(asOfDate))
                    .limit(limit)
                    .toList();
        }
    }

    private static final class CapturingOccurrenceRepository implements RecurringOccurrenceRepository {
        private final List<RecurringOccurrence> saved = new ArrayList<>();

        @Override
        public RecurringOccurrence save(RecurringOccurrence occurrence) {
            saved.add(occurrence);
            return occurrence;
        }

        @Override
        public Optional<RecurringOccurrence> findByRecurringAndDate(
                TenantId tenantId,
                RecurringId recurringId,
                LocalDate scheduledDate
        ) {
            return saved.stream()
                    .filter(o -> o.recurringId().equals(recurringId) && o.scheduledDate().equals(scheduledDate))
                    .findFirst();
        }
    }
}
