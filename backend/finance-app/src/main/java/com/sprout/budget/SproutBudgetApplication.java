package com.sprout.budget;

import com.sprout.budget.config.AuthProperties;
import com.sprout.budget.config.CorsProperties;
import com.sprout.budget.config.CurrencyProperties;
import com.sprout.budget.config.DeploymentProperties;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;

@SpringBootApplication(scanBasePackages = "com.sprout.budget")
@EnableConfigurationProperties({AuthProperties.class, DeploymentProperties.class, CorsProperties.class, CurrencyProperties.class})
public class SproutBudgetApplication {

    public static void main(String[] args) {
        SpringApplication.run(SproutBudgetApplication.class, args);
    }
}
