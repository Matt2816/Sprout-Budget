package com.sprout.budget.application.insights;

import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.Map;

/**
 * Net spend/income classification for transaction aggregates.
 * Expenses are stored negative; income positive. Category-level nets may include refunds.
 */
public final class TransactionSpendMath {

    private static final String INCOME_SLUG = "income";

    private TransactionSpendMath() {
    }

    public record Totals(
            BigDecimal income,
            BigDecimal expenses,
            Map<CategoryId, BigDecimal> expenseByCategory
    ) {
    }

    public static BigDecimal netExpenseMagnitude(BigDecimal netAmount) {
        if (netAmount == null || netAmount.signum() >= 0) {
            return BigDecimal.ZERO;
        }
        return netAmount.abs();
    }

    public static Totals classifyByCategory(
            Map<CategoryId, BigDecimal> rawByCategory,
            Map<CategoryId, Category> categoryById
    ) {
        BigDecimal income = BigDecimal.ZERO;
        BigDecimal expenses = BigDecimal.ZERO;
        Map<CategoryId, BigDecimal> expenseByCategory = new HashMap<>();

        for (Map.Entry<CategoryId, BigDecimal> entry : rawByCategory.entrySet()) {
            BigDecimal amount = entry.getValue();
            if (amount == null || amount.signum() == 0) {
                continue;
            }
            Category category = categoryById.get(entry.getKey());
            boolean isIncomeCategory = category != null && INCOME_SLUG.equals(category.slug());
            if (isIncomeCategory) {
                income = income.add(amount);
            } else if (amount.signum() < 0) {
                BigDecimal spent = amount.abs();
                expenses = expenses.add(spent);
                expenseByCategory.put(entry.getKey(), spent);
            } else {
                expenses = expenses.subtract(amount);
            }
        }

        if (expenses.signum() < 0) {
            expenses = BigDecimal.ZERO;
        }

        return new Totals(income, expenses, expenseByCategory);
    }
}
