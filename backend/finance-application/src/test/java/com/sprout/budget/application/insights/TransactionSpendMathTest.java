package com.sprout.budget.application.insights;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.tenant.TenantId;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Map;
import org.junit.jupiter.api.Test;

class TransactionSpendMathTest {

    private static final CategoryId COFFEE_ID = CategoryId.parse("10000000-0000-0000-0000-00000000000a");
    private static final CategoryId INCOME_ID = CategoryId.parse("10000000-0000-0000-0000-000000000008");

    @Test
    void refundInExpenseCategoryReducesExpensesInsteadOfIncreasingIncome() {
        Category coffee = category(COFFEE_ID, "coffee");
        Category income = category(INCOME_ID, "income");

        Map<CategoryId, BigDecimal> raw = Map.of(
                COFFEE_ID, new BigDecimal("-70"),
                INCOME_ID, new BigDecimal("3000")
        );

        TransactionSpendMath.Totals totals = TransactionSpendMath.classifyByCategory(
                raw,
                Map.of(COFFEE_ID, coffee, INCOME_ID, income)
        );

        assertEquals(new BigDecimal("3000"), totals.income());
        assertEquals(new BigDecimal("70"), totals.expenses());
    }

    @Test
    void netRefundCategoryReducesTotalExpenses() {
        Category coffee = category(COFFEE_ID, "coffee");

        Map<CategoryId, BigDecimal> raw = Map.of(
                COFFEE_ID, new BigDecimal("30")
        );

        TransactionSpendMath.Totals totals = TransactionSpendMath.classifyByCategory(
                raw,
                Map.of(COFFEE_ID, coffee)
        );

        assertEquals(BigDecimal.ZERO, totals.income());
        assertEquals(BigDecimal.ZERO, totals.expenses());
    }

    @Test
    void netExpenseMagnitudeReturnsZeroForRefunds() {
        assertEquals(BigDecimal.ZERO, TransactionSpendMath.netExpenseMagnitude(new BigDecimal("25")));
        assertEquals(new BigDecimal("25"), TransactionSpendMath.netExpenseMagnitude(new BigDecimal("-25")));
    }

    @Test
    void customRangeRejectsInvertedDates() {
        assertThrows(
                IllegalArgumentException.class,
                () -> InsightsPeriod.resolve(
                        InsightsPreset.CUSTOM,
                        java.time.LocalDate.of(2026, 8, 30),
                        java.time.LocalDate.of(2026, 8, 1),
                        java.time.LocalDate.of(2026, 8, 30)
                )
        );
    }

    private static Category category(CategoryId id, String slug) {
        return new Category(
                id,
                TenantId.BOOTSTRAP,
                slug,
                slug,
                "icon",
                "#000000",
                0,
                true,
                null,
                Instant.parse("2026-01-01T00:00:00Z")
        );
    }
}
