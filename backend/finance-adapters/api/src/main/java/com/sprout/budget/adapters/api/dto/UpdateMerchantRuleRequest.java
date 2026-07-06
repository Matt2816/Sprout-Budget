package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.merchant.MatchType;

public record UpdateMerchantRuleRequest(
        String pattern,
        String categoryId,
        MatchType matchType,
        Integer priority,
        Boolean enabled
) {}
