package com.sprout.budget.application.result;

import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.domain.transaction.Transaction;

import java.math.BigDecimal;
import java.util.List;

public record MerchantInsightResult(
        String merchant,
        InsightsPeriod period,
        BigDecimal totalSpent,
        long transactionCount,
        List<MonthlyTotal> monthlyTotals,
        List<Transaction> transactions,
        String nextCursor
) {
    public record MonthlyTotal(
            String month,
            BigDecimal amount
    ) {}
}
