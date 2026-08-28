package com.sprout.budget.application.result;

import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;

public record CategorySummaryResult(
        YearMonth month,
        LocalDate periodStart,
        LocalDate periodEnd,
        List<CategorySummaryItem> categories
) {}
