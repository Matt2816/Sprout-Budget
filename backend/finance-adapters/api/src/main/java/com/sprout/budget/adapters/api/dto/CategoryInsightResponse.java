package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.application.result.CategoryInsightResult;

import java.util.List;
import java.util.Map;

public record CategoryInsightResponse(
        Map<String, Object> category,
        Map<String, Object> period,
        String totalSpent,
        double shareOfSpending,
        List<Map<String, String>> monthlyTotals,
        Map<String, Object> transactions
) {
    public static CategoryInsightResponse from(CategoryInsightResult result) {
        InsightsPeriod period = result.period();
        return new CategoryInsightResponse(
                Map.of(
                        "id", result.categoryId(),
                        "name", result.categoryName(),
                        "color", result.color() == null ? "gold" : result.color()
                ),
                Map.of(
                        "from", period.from().toString(),
                        "to", period.toInclusive().toString(),
                        "label", period.label(),
                        "preset", period.preset().toApiValue()
                ),
                result.totalSpent().toPlainString(),
                result.shareOfSpending(),
                result.monthlyTotals().stream()
                        .map(row -> Map.of(
                                "month", row.month(),
                                "amount", row.amount().toPlainString()
                        ))
                        .toList(),
                Map.of(
                        "items", result.transactions().stream()
                                .map(TransactionResponse::from)
                                .toList(),
                        "nextCursor", result.nextCursor() == null ? "" : result.nextCursor()
                )
        );
    }
}
