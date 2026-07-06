package com.sprout.budget;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication(scanBasePackages = "com.sprout.budget")
public class SproutBudgetApplication {

    public static void main(String[] args) {
        SpringApplication.run(SproutBudgetApplication.class, args);
    }
}
