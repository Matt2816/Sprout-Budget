package com.sprout.budget.adapters.persistence.service;

import com.sprout.budget.application.result.ProcessDueRecurringResult;
import com.sprout.budget.application.usecase.ProcessDueRecurringUseCase;
import com.sprout.budget.application.usecase.ProcessDueRecurringUseCase.OccurrenceCounts;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Claims due recurring rows under SKIP LOCKED and processes each rule in the same transaction.
 */
@Service
public class ProcessDueRecurringService {

    private final RecurringTransactionRepository recurringRepository;
    private final ProcessDueRecurringUseCase processDueRecurringUseCase;

    public ProcessDueRecurringService(
            RecurringTransactionRepository recurringRepository,
            ProcessDueRecurringUseCase processDueRecurringUseCase
    ) {
        this.recurringRepository = recurringRepository;
        this.processDueRecurringUseCase = processDueRecurringUseCase;
    }

    public ProcessDueRecurringResult execute(LocalDate asOf, int batchLimit) {
        int rulesProcessed = 0;
        int created = 0;
        int duplicate = 0;
        int skipped = 0;

        for (int i = 0; i < batchLimit; i++) {
            Optional<OccurrenceCounts> counts = processNextDue(asOf);
            if (counts.isEmpty()) {
                break;
            }
            rulesProcessed++;
            created += counts.get().created();
            duplicate += counts.get().duplicate();
            skipped += counts.get().skipped();
        }

        return new ProcessDueRecurringResult(rulesProcessed, created, duplicate, skipped);
    }

    @Transactional
    public Optional<OccurrenceCounts> processNextDue(LocalDate asOfDate) {
        List<RecurringTransaction> dueRules = recurringRepository.findDueForProcessing(asOfDate, 1);
        if (dueRules.isEmpty()) {
            return Optional.empty();
        }
        return Optional.of(processDueRecurringUseCase.processRule(dueRules.getFirst(), asOfDate));
    }
}
