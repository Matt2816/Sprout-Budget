package com.sprout.budget.financeapp.scheduler;

import com.sprout.budget.adapters.persistence.service.ProcessDueRecurringService;
import com.sprout.budget.application.result.ProcessDueRecurringResult;
import com.sprout.budget.financeapp.config.RecurringProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
@ConditionalOnProperty(prefix = "sprout.recurring", name = "scheduler-enabled", havingValue = "true", matchIfMissing = true)
public class RecurringTransactionScheduler {

    private static final Logger log = LoggerFactory.getLogger(RecurringTransactionScheduler.class);

    private final ProcessDueRecurringService processDueRecurringService;
    private final RecurringProperties properties;

    public RecurringTransactionScheduler(
            ProcessDueRecurringService processDueRecurringService,
            RecurringProperties properties
    ) {
        this.processDueRecurringService = processDueRecurringService;
        this.properties = properties;
    }

    @Scheduled(cron = "${sprout.recurring.scheduler-cron:0 */15 * * * *}")
    public void processDueRecurringTransactions() {
        ProcessDueRecurringResult result = processDueRecurringService.execute(
                java.time.LocalDate.now(),
                properties.batchSize()
        );
        if (result.rulesProcessed() > 0) {
            log.info(
                    "Recurring scheduler processed rules={} created={} duplicate={} skipped={}",
                    result.rulesProcessed(),
                    result.occurrencesCreated(),
                    result.occurrencesDuplicate(),
                    result.occurrencesSkipped()
            );
        }
    }
}
