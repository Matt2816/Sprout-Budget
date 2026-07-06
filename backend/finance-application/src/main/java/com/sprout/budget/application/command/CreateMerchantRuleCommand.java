package com.sprout.budget.application.command;

import com.sprout.budget.domain.merchant.MatchType;

public record CreateMerchantRuleCommand(
        String pattern,
        String categoryId,
        MatchType matchType,
        int priority
) {
    public CreateMerchantRuleCommand {
        if (priority <= 0) {
            priority = 100;
        }
    }
}
