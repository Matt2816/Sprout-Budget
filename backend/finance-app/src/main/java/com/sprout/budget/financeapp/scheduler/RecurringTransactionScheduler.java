package com.sprout.budget.financeapp.scheduler;

import com.sprout.budget.adapters.persistence.service.ProcessDueRecurringService;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.result.ProcessDueRecurringResult;
import com.sprout.budget.financeapp.config.RecurringProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Posts due recurring transactions on a cron and once at startup so missed dates
 * are caught up immediately after deploy (ProcessDueRecurringUseCase catch-up).
 */
@Component
@ConditionalOnProperty(prefix = "sprout.recurring", name = "scheduler-enabled", havingValue = "true", matchIfMissing = true)
public class RecurringTransactionScheduler {

    private static final Logger log = LoggerFactory.getLogger(RecurringTransactionScheduler.class);

    private final ProcessDueRecurringService processDueRecurringService;
    private final RecurringProperties properties;
    private final ClockPort clock;

    public RecurringTransactionScheduler(
            ProcessDueRecurringService processDueRecurringService,
            RecurringProperties properties,
            ClockPort clock
    ) {
        this.processDueRecurringService = processDueRecurringService;
        this.properties = properties;
        this.clock = clock;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void processDueOnStartup() {
        log.info("Recurring scheduler running startup catch-up");
        try {
            processDueRecurringTransactions();
        } catch (RuntimeException ex) {
            log.error("Recurring scheduler startup catch-up failed; API will stay up", ex);
        }
    }

    @Scheduled(cron = "${sprout.recurring.scheduler-cron:0 */15 * * * *}")
    public void processDueRecurringTransactions() {
        ProcessDueRecurringResult result = processDueRecurringService.execute(
                clock.today(),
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
