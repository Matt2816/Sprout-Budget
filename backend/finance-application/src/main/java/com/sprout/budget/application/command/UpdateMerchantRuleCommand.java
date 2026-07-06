package com.sprout.budget.application.command;

import com.sprout.budget.domain.merchant.MatchType;

public record UpdateMerchantRuleCommand(
        String pattern,
        String categoryId,
        MatchType matchType,
        Integer priority,
        Boolean enabled
) {}
