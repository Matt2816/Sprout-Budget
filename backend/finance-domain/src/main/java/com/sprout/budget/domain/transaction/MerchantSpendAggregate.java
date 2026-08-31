package com.sprout.budget.domain.transaction;

import java.math.BigDecimal;

public record MerchantSpendAggregate(
        String merchant,
        BigDecimal total
) {}
