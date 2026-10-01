package com.sprout.budget.adapters.persistence.jpa;

import java.math.BigDecimal;
import java.util.UUID;

public interface MonthlyCategorySpendProjection {

    int getYear();

    int getMonth();

    UUID getCategoryId();

    BigDecimal getTotal();
}
