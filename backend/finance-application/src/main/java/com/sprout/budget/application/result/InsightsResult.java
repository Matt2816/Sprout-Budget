package com.sprout.budget.application.result;

import com.sprout.budget.application.insights.InsightsPeriod;

import java.math.BigDecimal;
import java.util.List;

public record InsightsResult(
        InsightsPeriod period,
        Summary summary,
        SpendSection spend,
        SurplusSection surplus,
        TrendsSection trends,
        CompareSection compare
) {
    public record Summary(
            long transactionCount,
            BigDecimal income,
            BigDecimal expenses,
            BigDecimal surplus,
            BigDecimal savingsRate,
            String leadSpend,
            String leadSurplus
    ) {}

    public record SpendSection(
            List<MonthlyBar> monthlyBars,
            List<CategoryShare> categoryShares,
            List<RankedCategory> topCategories,
            List<RankedMerchant> topMerchants
    ) {}

    public record SurplusSection(
            String observation,
            String categoryName,
            BigDecimal delta,
            List<RankedMerchant> topIncomeSources
    ) {}

    public record CompareSection(
            boolean available,
            String label,
            CompareSide current,
            CompareSide prior,
            BigDecimal spendDelta,
            BigDecimal surplusDelta,
            List<CategoryDelta> categoryDeltas,
            List<IncomeSourceDelta> incomeSourceDeltas
    ) {
        public static CompareSection unavailable() {
            return new CompareSection(false, null, null, null, null, null, List.of(), List.of());
        }
    }

    public record CompareSide(
            String from,
            String to,
            String label,
            BigDecimal income,
            BigDecimal expenses,
            BigDecimal surplus
    ) {}

    public record CategoryDelta(
            int rank,
            String categoryId,
            String name,
            BigDecimal amount,
            BigDecimal priorAmount,
            BigDecimal delta,
            String color
    ) {}

    public record IncomeSourceDelta(
            int rank,
            String merchant,
            BigDecimal amount,
            BigDecimal priorAmount,
            BigDecimal delta
    ) {}

    public record MonthlyBar(
            String month,
            String label,
            List<BarSegment> segments
    ) {}

    public record BarSegment(
            String categoryId,
            String name,
            BigDecimal amount,
            String color
    ) {}

    public record CategoryShare(
            String categoryId,
            String name,
            BigDecimal amount,
            double percent,
            String color
    ) {}

    public record RankedCategory(
            int rank,
            String categoryId,
            String name,
            BigDecimal amount,
            double share,
            String color
    ) {}

    public record RankedMerchant(
            int rank,
            String merchant,
            BigDecimal amount,
            double share
    ) {}

    public record TrendsSection(
            String granularity,
            List<TrendPoint> spent,
            List<TrendPoint> saved
    ) {}

    public record TrendPoint(
            String period,
            BigDecimal amount
    ) {}
}
