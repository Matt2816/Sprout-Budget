package com.sprout.budget.domain.transaction;

import java.math.BigDecimal;

public record MonthlyTotalAggregate(
        int year,
        int month,
        BigDecimal total
) {}
