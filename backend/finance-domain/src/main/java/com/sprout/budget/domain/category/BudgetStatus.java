package com.sprout.budget.domain.category;

import java.math.BigDecimal;
import java.math.RoundingMode;

public enum BudgetStatus {
    OK,
    WARN,
    OVER;

    public record Evaluation(
            BudgetStatus status,
            BigDecimal remaining,
            BigDecimal overAmount
    ) {}

    public static Evaluation evaluate(BigDecimal spent, BigDecimal budget) {
        BigDecimal safeSpent = spent == null ? BigDecimal.ZERO : spent;
        if (budget == null || budget.compareTo(BigDecimal.ZERO) <= 0) {
            return new Evaluation(OK, null, null);
        }
        if (safeSpent.compareTo(budget) > 0) {
            return new Evaluation(OVER, null, safeSpent.subtract(budget));
        }
        BigDecimal ratio = safeSpent.divide(budget, 4, RoundingMode.HALF_UP);
        if (ratio.compareTo(new BigDecimal("0.9")) >= 0) {
            return new Evaluation(WARN, budget.subtract(safeSpent), null);
        }
        return new Evaluation(OK, budget.subtract(safeSpent), null);
    }

    public String apiValue() {
        return name().toLowerCase();
    }

    public static BudgetStatus fromApiValue(String value) {
        if (value == null || value.isBlank()) {
            return OK;
        }
        return switch (value.trim().toLowerCase()) {
            case "warn" -> WARN;
            case "over" -> OVER;
            default -> OK;
        };
    }
}
