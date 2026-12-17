package com.sprout.budget.adapters.api.dto;

import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.application.result.InsightsResult;

import java.util.HashMap;
import java.util.Map;

public record InsightsResponse(
        Map<String, Object> period,
        Map<String, Object> summary,
        Map<String, Object> spend,
        Map<String, Object> surplus,
        Map<String, Object> trends,
        Map<String, Object> compare
) {
    public static InsightsResponse from(InsightsResult result) {
        InsightsPeriod period = result.period();
        return new InsightsResponse(
                Map.of(
                        "from", period.from().toString(),
                        "to", period.toInclusive().toString(),
                        "label", period.label(),
                        "preset", period.preset().toApiValue()
                ),
                summaryMap(result.summary()),
                spendMap(result.spend()),
                surplusMap(result.surplus()),
                trendsMap(result.trends()),
                compareMap(result.compare())
        );
    }

    private static Map<String, Object> summaryMap(InsightsResult.Summary summary) {
        HashMap<String, Object> map = new HashMap<>();
        map.put("transactionCount", summary.transactionCount());
        map.put("income", summary.income().toPlainString());
        map.put("expenses", summary.expenses().toPlainString());
        map.put("surplus", summary.surplus().toPlainString());
        map.put("savingsRate", summary.savingsRate());
        map.put("leadSpend", summary.leadSpend());
        map.put("leadSurplus", summary.leadSurplus());
        return map;
    }

    private static Map<String, Object> spendMap(InsightsResult.SpendSection spend) {
        return Map.of(
                "monthlyBars", spend.monthlyBars().stream().map(bar -> Map.of(
                        "month", bar.month(),
                        "label", bar.label(),
                        "segments", bar.segments().stream().map(seg -> Map.of(
                                "categoryId", seg.categoryId() == null ? "" : seg.categoryId(),
                                "name", seg.name(),
                                "amount", seg.amount().toPlainString(),
                                "color", seg.color()
                        )).toList()
                )).toList(),
                "categoryShares", spend.categoryShares().stream().map(share -> Map.of(
                        "categoryId", share.categoryId() == null ? "" : share.categoryId(),
                        "name", share.name(),
                        "amount", share.amount().toPlainString(),
                        "percent", share.percent(),
                        "color", share.color()
                )).toList(),
                "topCategories", spend.topCategories().stream().map(cat -> Map.of(
                        "rank", cat.rank(),
                        "categoryId", cat.categoryId(),
                        "name", cat.name(),
                        "amount", cat.amount().toPlainString(),
                        "share", cat.share(),
                        "color", cat.color()
                )).toList(),
                "topMerchants", spend.topMerchants().stream().map(merchant -> Map.of(
                        "rank", merchant.rank(),
                        "merchant", merchant.merchant(),
                        "amount", merchant.amount().toPlainString(),
                        "share", merchant.share()
                )).toList()
        );
    }

    private static Map<String, Object> surplusMap(InsightsResult.SurplusSection surplus) {
        HashMap<String, Object> map = new HashMap<>();
        if (surplus.observation() != null) {
            map.put("observation", surplus.observation());
            map.put("priorPeriodComparison", Map.of(
                    "name", surplus.categoryName(),
                    "delta", surplus.delta().toPlainString()
            ));
        }
        map.put(
                "topIncomeSources",
                surplus.topIncomeSources().stream().map(source -> Map.of(
                        "rank", source.rank(),
                        "merchant", source.merchant(),
                        "amount", source.amount().toPlainString(),
                        "share", source.share()
                )).toList()
        );
        return map;
    }

    private static Map<String, Object> trendsMap(InsightsResult.TrendsSection trends) {
        return Map.of(
                "granularity", trends.granularity(),
                "spent", trends.spent().stream()
                        .map(point -> Map.of(
                                "period", point.period(),
                                "amount", point.amount().toPlainString()
                        ))
                        .toList(),
                "saved", trends.saved().stream()
                        .map(point -> Map.of(
                                "period", point.period(),
                                "amount", point.amount().toPlainString()
                        ))
                        .toList()
        );
    }

    private static Map<String, Object> compareMap(InsightsResult.CompareSection compare) {
        if (compare == null || !compare.available()) {
            return Map.of("available", false);
        }
        HashMap<String, Object> map = new HashMap<>();
        map.put("available", true);
        map.put("label", compare.label());
        map.put("current", sideMap(compare.current()));
        map.put("prior", sideMap(compare.prior()));
        map.put("spendDelta", compare.spendDelta().toPlainString());
        map.put("surplusDelta", compare.surplusDelta().toPlainString());
        map.put("categoryDeltas", compare.categoryDeltas().stream().map(delta -> {
            HashMap<String, Object> row = new HashMap<>();
            row.put("rank", delta.rank());
            row.put("categoryId", delta.categoryId());
            row.put("name", delta.name());
            row.put("amount", delta.amount().toPlainString());
            row.put("priorAmount", delta.priorAmount().toPlainString());
            row.put("delta", delta.delta().toPlainString());
            row.put("color", delta.color());
            return row;
        }).toList());
        map.put("incomeSourceDeltas", compare.incomeSourceDeltas().stream().map(delta -> {
            HashMap<String, Object> row = new HashMap<>();
            row.put("rank", delta.rank());
            row.put("merchant", delta.merchant());
            row.put("amount", delta.amount().toPlainString());
            row.put("priorAmount", delta.priorAmount().toPlainString());
            row.put("delta", delta.delta().toPlainString());
            return row;
        }).toList());
        return map;
    }

    private static Map<String, Object> sideMap(InsightsResult.CompareSide side) {
        HashMap<String, Object> map = new HashMap<>();
        map.put("from", side.from());
        map.put("to", side.to());
        map.put("label", side.label());
        map.put("income", side.income().toPlainString());
        map.put("expenses", side.expenses().toPlainString());
        map.put("surplus", side.surplus().toPlainString());
        return map;
    }
}
