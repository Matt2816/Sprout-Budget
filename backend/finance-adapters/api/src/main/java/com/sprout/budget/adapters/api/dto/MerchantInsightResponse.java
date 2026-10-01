package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.application.result.MerchantInsightResult;

import java.util.List;
import java.util.Map;

public record MerchantInsightResponse(
        Map<String, Object> merchant,
        Map<String, Object> period,
        String totalSpent,
        long transactionCount,
        List<Map<String, String>> monthlyTotals,
        Map<String, Object> transactions
) {
    public static MerchantInsightResponse from(MerchantInsightResult result) {
        InsightsPeriod period = result.period();
        return new MerchantInsightResponse(
                Map.of(
                        "name", result.merchant()
                ),
                Map.of(
                        "from", period.from().toString(),
                        "to", period.toInclusive().toString(),
                        "label", period.label(),
                        "preset", period.preset().toApiValue()
                ),
                result.totalSpent().toPlainString(),
                result.transactionCount(),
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
