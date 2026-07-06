package com.sprout.budget.adapters.persistence.config;

import org.springframework.boot.autoconfigure.domain.EntityScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;

@Configuration
@EnableJpaRepositories(basePackages = "com.sprout.budget.adapters.persistence.jpa")
@EntityScan(basePackages = "com.sprout.budget.adapters.persistence.entity")
public class PersistenceConfig {
}
