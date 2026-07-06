package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.domain.merchant.MatchType;
import jakarta.validation.constraints.NotBlank;

public record CreateMerchantRuleRequest(
        @NotBlank String pattern,
        @NotBlank String categoryId,
        MatchType matchType,
        int priority
) {}
