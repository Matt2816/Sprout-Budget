package com.sprout.budget.domain.merchant.config;

public record BrandRuleDefinition(String pattern, String canonical, int priority)
        implements Comparable<BrandRuleDefinition> {

    @Override
    public int compareTo(BrandRuleDefinition other) {
        return Integer.compare(priority, other.priority);
    }
}
