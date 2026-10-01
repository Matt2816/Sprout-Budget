package com.sprout.budget.adapters.persistence.jpa;

import java.math.BigDecimal;

public interface MerchantSpendProjection {

    String getMerchant();

    BigDecimal getTotal();
}
