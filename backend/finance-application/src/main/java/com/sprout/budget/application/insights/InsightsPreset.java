package com.sprout.budget.application.insights;

public enum InsightsPreset {
    THIS_MONTH,
    TRAILING_12_MONTHS,
    ALL_TIME,
    TRAILING_30_DAYS,
    CUSTOM;

    public static InsightsPreset fromApi(String value) {
        if (value == null || value.isBlank()) {
            return CUSTOM;
        }
        return switch (value) {
            case "this_month" -> THIS_MONTH;
            case "trailing_12_months" -> TRAILING_12_MONTHS;
            case "all_time" -> ALL_TIME;
            case "trailing_30_days" -> TRAILING_30_DAYS;
            default -> CUSTOM;
        };
    }

    public String toApiValue() {
        return switch (this) {
            case THIS_MONTH -> "this_month";
            case TRAILING_12_MONTHS -> "trailing_12_months";
            case ALL_TIME -> "all_time";
            case TRAILING_30_DAYS -> "trailing_30_days";
            case CUSTOM -> "custom";
        };
    }
}
