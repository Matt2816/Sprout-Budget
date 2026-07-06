package com.sprout.budget.domain.merchant.config;

public record MerchantCategoryRuleDefinition(String pattern, String categorySlug, int priority)
        implements Comparable<MerchantCategoryRuleDefinition> {

    @Override
    public int compareTo(MerchantCategoryRuleDefinition other) {
        return Integer.compare(priority, other.priority);
    }
}
