package com.sprout.budget.domain.merchant.config;

import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;

public record NormalizationRuleDefinition(
        String ruleName,
        String pattern,
        String replacement,
        int priority
) implements Comparable<NormalizationRuleDefinition> {

    @Override
    public int compareTo(NormalizationRuleDefinition other) {
        return Integer.compare(priority, other.priority);
    }
}
