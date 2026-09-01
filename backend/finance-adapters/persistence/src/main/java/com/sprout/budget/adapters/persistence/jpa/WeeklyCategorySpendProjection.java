package com.sprout.budget.adapters.persistence.jpa;

import java.math.BigDecimal;
import java.util.UUID;

public interface WeeklyCategorySpendProjection {

    int getIsoYear();

    int getIsoWeek();

    UUID getCategoryId();

    BigDecimal getTotal();
}
