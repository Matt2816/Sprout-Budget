package com.sprout.budget.adapters.persistence.jpa;

import java.math.BigDecimal;
import java.util.UUID;

public interface CategorySpendProjection {

    UUID getCategoryId();

    BigDecimal getTotal();
}
