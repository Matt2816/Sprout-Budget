package com.sprout.budget.adapters.persistence.service;

import com.sprout.budget.adapters.persistence.tenant.TenantScope;
import com.sprout.budget.application.result.ProcessDueRecurringResult;
import com.sprout.budget.application.usecase.ProcessDueRecurringUseCase;
import com.sprout.budget.application.usecase.ProcessDueRecurringUseCase.OccurrenceCounts;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.tenant.TenantId;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Discovers tenants with due recurring rules (SECURITY DEFINER), then claims and
 * processes each rule under that tenant's RLS session so FORCE RLS does not hide rows.
 * Catch-up for missed dates is handled inside {@link ProcessDueRecurringUseCase#processRule}.
 */
@Service
public class ProcessDueRecurringService {

    private static final Logger log = LoggerFactory.getLogger(ProcessDueRecurringService.class);

    private final RecurringTransactionRepository recurringRepository;
    private final ProcessDueRecurringUseCase processDueRecurringUseCase;
    private final TransactionTemplate transactionTemplate;

    public ProcessDueRecurringService(
            RecurringTransactionRepository recurringRepository,
            ProcessDueRecurringUseCase processDueRecurringUseCase,
            PlatformTransactionManager transactionManager
    ) {
        this.recurringRepository = recurringRepository;
        this.processDueRecurringUseCase = processDueRecurringUseCase;
        this.transactionTemplate = new TransactionTemplate(transactionManager);
    }

    public ProcessDueRecurringResult execute(LocalDate asOf, int batchLimit) {
        // Discovery uses SECURITY DEFINER — no TenantScope / JWT required.
        List<TenantId> tenantsWithDue = transactionTemplate.execute(status ->
                recurringRepository.findTenantIdsWithDue(asOf)
        );
        if (tenantsWithDue == null || tenantsWithDue.isEmpty()) {
            return new ProcessDueRecurringResult(0, 0, 0, 0);
        }

        int rulesProcessed = 0;
        int created = 0;
        int duplicate = 0;
        int skipped = 0;

        for (TenantId tenantId : tenantsWithDue) {
            int remaining = batchLimit - rulesProcessed;
            if (remaining <= 0) {
                break;
            }

            TenantPassResult tenantResult = TenantScope.call(
                    tenantId,
                    () -> processTenantDue(asOf, remaining)
            );

            rulesProcessed += tenantResult.rulesProcessed();
            created += tenantResult.created();
            duplicate += tenantResult.duplicate();
            skipped += tenantResult.skipped();

            if (tenantResult.rulesProcessed() > 0) {
                log.debug(
                        "Recurring tenant processed tenant={} rules={} created={} duplicate={} skipped={}",
                        tenantId.value(),
                        tenantResult.rulesProcessed(),
                        tenantResult.created(),
                        tenantResult.duplicate(),
                        tenantResult.skipped()
                );
            }
        }

        return new ProcessDueRecurringResult(rulesProcessed, created, duplicate, skipped);
    }

    private TenantPassResult processTenantDue(LocalDate asOfDate, int batchLimit) {
        int rulesProcessed = 0;
        int created = 0;
        int duplicate = 0;
        int skipped = 0;

        for (int i = 0; i < batchLimit; i++) {
            Optional<OccurrenceCounts> counts = processNextDue(asOfDate);
            if (counts.isEmpty()) {
                break;
            }
            rulesProcessed++;
            created += counts.get().created();
            duplicate += counts.get().duplicate();
            skipped += counts.get().skipped();
        }

        return new TenantPassResult(rulesProcessed, created, duplicate, skipped);
    }

    /**
     * Claims one due rule under SKIP LOCKED and processes catch-up occurrences in the same TX.
     */
    private Optional<OccurrenceCounts> processNextDue(LocalDate asOfDate) {
        return transactionTemplate.execute(status -> {
            List<RecurringTransaction> dueRules = recurringRepository.findDueForProcessing(asOfDate, 1);
            if (dueRules.isEmpty()) {
                return Optional.empty();
            }
            return Optional.of(processDueRecurringUseCase.processRule(dueRules.getFirst(), asOfDate));
        });
    }

    private record TenantPassResult(int rulesProcessed, int created, int duplicate, int skipped) {}
}
