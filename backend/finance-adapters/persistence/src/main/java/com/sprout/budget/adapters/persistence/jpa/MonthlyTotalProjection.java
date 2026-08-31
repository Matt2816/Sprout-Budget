package com.sprout.budget.adapters.persistence.jpa;

import java.math.BigDecimal;

public interface MonthlyTotalProjection {

    int getYear();

    int getMonth();

    BigDecimal getTotal();
}
