package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.merchant.MerchantRule;

public record MerchantRuleResponse(
        String id,
        String pattern,
        String normalizedPattern,
        String matchType,
        String categoryId,
        int priority,
        boolean enabled,
        boolean global
) {
    public static MerchantRuleResponse from(MerchantRule rule) {
        return new MerchantRuleResponse(
                rule.id().value().toString(),
                rule.pattern(),
                rule.normalizedPattern(),
                rule.matchType().name(),
                rule.categoryId().value().toString(),
                rule.priority(),
                rule.enabled(),
                rule.isGlobal()
        );
    }
}
