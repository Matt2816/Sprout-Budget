package com.sprout.budget.domain.category;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class BudgetStatusTest {

    @Test
    void nullBudgetReturnsOkWithoutRemainingOrOver() {
        BudgetStatus.Evaluation evaluation = BudgetStatus.evaluate(new BigDecimal("50"), null);
        assertEquals(BudgetStatus.OK, evaluation.status());
        assertNull(evaluation.remaining());
        assertNull(evaluation.overAmount());
    }

    @Test
    void zeroBudgetReturnsOkWithoutRemainingOrOver() {
        BudgetStatus.Evaluation evaluation = BudgetStatus.evaluate(new BigDecimal("50"), BigDecimal.ZERO);
        assertEquals(BudgetStatus.OK, evaluation.status());
        assertNull(evaluation.remaining());
        assertNull(evaluation.overAmount());
    }

    @Test
    void underNinetyPercentReturnsOkWithRemaining() {
        BudgetStatus.Evaluation evaluation = BudgetStatus.evaluate(new BigDecimal("80"), new BigDecimal("100"));
        assertEquals(BudgetStatus.OK, evaluation.status());
        assertEquals(new BigDecimal("20"), evaluation.remaining());
        assertNull(evaluation.overAmount());
    }

    @Test
    void atNinetyPercentReturnsWarn() {
        BudgetStatus.Evaluation evaluation = BudgetStatus.evaluate(new BigDecimal("90"), new BigDecimal("100"));
        assertEquals(BudgetStatus.WARN, evaluation.status());
        assertEquals(new BigDecimal("10"), evaluation.remaining());
        assertNull(evaluation.overAmount());
    }

    @Test
    void overBudgetReturnsOverWithOverAmount() {
        BudgetStatus.Evaluation evaluation = BudgetStatus.evaluate(new BigDecimal("110"), new BigDecimal("100"));
        assertEquals(BudgetStatus.OVER, evaluation.status());
        assertNull(evaluation.remaining());
        assertEquals(new BigDecimal("10"), evaluation.overAmount());
    }
}
