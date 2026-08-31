package com.sprout.budget.application.result;

import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.domain.transaction.Transaction;

import java.math.BigDecimal;
import java.util.List;

public record CategoryInsightResult(
        String categoryId,
        String categoryName,
        String color,
        InsightsPeriod period,
        BigDecimal totalSpent,
        double shareOfSpending,
        List<MonthlyTotal> monthlyTotals,
        List<Transaction> transactions,
        String nextCursor
) {
    public record MonthlyTotal(
            String month,
            BigDecimal amount
    ) {}
}
