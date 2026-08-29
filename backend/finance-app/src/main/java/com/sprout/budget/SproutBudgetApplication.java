package com.sprout.budget;

import com.sprout.budget.config.AuthProperties;
import com.sprout.budget.config.CorsProperties;
import com.sprout.budget.config.CurrencyProperties;
import com.sprout.budget.config.DeploymentProperties;
import com.sprout.budget.financeapp.config.RecurringProperties;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication(scanBasePackages = "com.sprout.budget")
@EnableScheduling
@EnableConfigurationProperties({
        AuthProperties.class,
        DeploymentProperties.class,
        CorsProperties.class,
        CurrencyProperties.class,
        RecurringProperties.class
})
public class SproutBudgetApplication {

    public static void main(String[] args) {
        SpringApplication.run(SproutBudgetApplication.class, args);
    }
}
