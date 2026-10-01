package com.sprout.budget.application.result;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;

public record RecurringSummaryResult(
        YearMonth month,
        LocalDate periodStart,
        LocalDate periodEnd,
        BigDecimal monthlyRecurringIn,
        BigDecimal monthlyRecurringOut,
        List<RecurringListItem> items
) {}
