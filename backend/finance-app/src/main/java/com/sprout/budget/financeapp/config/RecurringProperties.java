package com.sprout.budget.financeapp.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "sprout.recurring")
public record RecurringProperties(
        boolean schedulerEnabled,
        String schedulerCron,
        int batchSize
) {
    public RecurringProperties {
        if (batchSize <= 0) {
            batchSize = 50;
        }
        if (schedulerCron == null || schedulerCron.isBlank()) {
            schedulerCron = "0 */15 * * * *";
        }
    }
}
