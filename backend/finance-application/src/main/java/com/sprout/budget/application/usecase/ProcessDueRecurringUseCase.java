package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.result.IngestTransactionResult;
import com.sprout.budget.application.result.ProcessDueRecurringResult;
import com.sprout.budget.domain.port.RecurringOccurrenceRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.OccurrenceStatus;
import com.sprout.budget.domain.recurring.RecurringOccurrence;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.service.RecurrenceSchedule;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public class ProcessDueRecurringUseCase {

    private static final Logger log = LoggerFactory.getLogger(ProcessDueRecurringUseCase.class);
    static final int MAX_CATCHUP_PER_RULE = 50;

    private final RecurringTransactionRepository recurringRepository;
    private final RecurringOccurrenceRepository occurrenceRepository;
    private final IngestTransactionsUseCase ingestTransactionsUseCase;
    private final ClockPort clock;

    public ProcessDueRecurringUseCase(
            RecurringTransactionRepository recurringRepository,
            RecurringOccurrenceRepository occurrenceRepository,
            IngestTransactionsUseCase ingestTransactionsUseCase,
            ClockPort clock
    ) {
        this.recurringRepository = recurringRepository;
        this.occurrenceRepository = occurrenceRepository;
        this.ingestTransactionsUseCase = ingestTransactionsUseCase;
        this.clock = clock;
    }

    public ProcessDueRecurringResult execute(int batchLimit) {
        LocalDate asOf = clock.today();
        return execute(asOf, batchLimit);
    }

    public ProcessDueRecurringResult execute(LocalDate asOf, int batchLimit) {
        List<RecurringTransaction> dueRules = recurringRepository.findDueForProcessing(asOf, batchLimit);

        int rulesProcessed = 0;
        int created = 0;
        int duplicate = 0;
        int skipped = 0;

        for (RecurringTransaction rule : dueRules) {
            OccurrenceCounts counts = processRule(rule, asOf);
            rulesProcessed++;
            created += counts.created();
            duplicate += counts.duplicate();
            skipped += counts.skipped();
        }

        return new ProcessDueRecurringResult(rulesProcessed, created, duplicate, skipped);
    }

    public OccurrenceCounts processRule(RecurringTransaction rule, LocalDate asOfDate) {
        if (!rule.active() || rule.isDeleted()) {
            return OccurrenceCounts.empty();
        }

        List<LocalDate> dueDates = RecurrenceSchedule.dueDatesUpTo(
                rule.nextDueDate(),
                rule.frequency(),
                rule.anchorDate(),
                asOfDate
        );

        if (dueDates.size() > MAX_CATCHUP_PER_RULE) {
            log.warn(
                    "Recurring catch-up capped recurringId={} due={} processing={} backlog={}",
                    rule.id().value(),
                    dueDates.size(),
                    MAX_CATCHUP_PER_RULE,
                    dueDates.size() - MAX_CATCHUP_PER_RULE
            );
            dueDates = dueDates.subList(0, MAX_CATCHUP_PER_RULE);
        }

        int created = 0;
        int duplicate = 0;
        int skipped = 0;
        LocalDate nextDue = rule.nextDueDate();

        for (LocalDate scheduledDate : dueDates) {
            OccurrenceStatus status = generateOccurrence(rule, scheduledDate);
            switch (status) {
                case CREATED -> created++;
                case DUPLICATE -> duplicate++;
                case SKIPPED -> skipped++;
            }
            nextDue = RecurrenceSchedule.advance(nextDue, rule.frequency(), rule.anchorDate());
        }

        if (!dueDates.isEmpty()) {
            RecurringTransaction updated = rule.withNextDueDate(nextDue).withUpdatedAt(clock.now());
            recurringRepository.save(updated);
            log.info(
                    "Recurring processed recurringId={} occurrences={} nextDue={}",
                    rule.id().value(),
                    dueDates.size(),
                    nextDue
            );
        }

        return new OccurrenceCounts(created, duplicate, skipped);
    }

    private OccurrenceStatus generateOccurrence(RecurringTransaction rule, LocalDate scheduledDate) {
        TenantId tenantId = rule.tenantId();
        Optional<RecurringOccurrence> existing = occurrenceRepository.findByRecurringAndDate(
                tenantId,
                rule.id(),
                scheduledDate
        );
        if (existing.isPresent()) {
            return existing.get().status();
        }

        String externalId = "recurring:" + rule.id().value() + ":" + scheduledDate;
        // Merchant is the recurring rule name (e.g. "Payroll"). Leave description null so
        // clients that prefer description over merchant still show the rule name.
        IngestTransactionCommand command = new IngestTransactionCommand(
                rule.name(),
                rule.signedAmount(),
                rule.currency(),
                scheduledDate,
                TransactionSource.RECURRING,
                ConfidenceLevel.HIGH,
                null,
                externalId,
                null,
                null,
                null,
                rule.categoryId()
        );

        IngestTransactionResult result = ingestTransactionsUseCase.ingestForTenant(tenantId, command);
        OccurrenceStatus status = toOccurrenceStatus(result);
        Transaction transaction = result.transaction();

        RecurringOccurrence occurrence = new RecurringOccurrence(
                UUID.randomUUID(),
                tenantId,
                rule.id(),
                scheduledDate,
                transaction == null ? null : transaction.id(),
                status,
                clock.now()
        );

        try {
            occurrenceRepository.save(occurrence);
        } catch (RuntimeException ex) {
            log.debug(
                    "Occurrence already recorded recurringId={} date={}",
                    rule.id().value(),
                    scheduledDate
            );
            return occurrenceRepository.findByRecurringAndDate(tenantId, rule.id(), scheduledDate)
                    .map(RecurringOccurrence::status)
                    .orElse(status);
        }

        return status;
    }

    private static OccurrenceStatus toOccurrenceStatus(IngestTransactionResult result) {
        return switch (result.status()) {
            case "created", "review" -> OccurrenceStatus.CREATED;
            case "duplicate" -> OccurrenceStatus.DUPLICATE;
            default -> OccurrenceStatus.SKIPPED;
        };
    }

    public record OccurrenceCounts(int created, int duplicate, int skipped) {
        static OccurrenceCounts empty() {
            return new OccurrenceCounts(0, 0, 0);
        }
    }
}
