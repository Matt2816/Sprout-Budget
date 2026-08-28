package com.sprout.budget.domain.transaction;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Currency;
import java.util.Objects;

public record Money(BigDecimal amount, Currency currency) {

    public Money {
        Objects.requireNonNull(amount, "amount");
        Objects.requireNonNull(currency, "currency");
        if (amount.scale() > 4) {
            amount = amount.setScale(4, RoundingMode.HALF_UP);
        }
    }

    public static Money of(String amount, String currencyCode) {
        String normalized = amount.trim().replace("$", "").replace(",", "");
        return new Money(new BigDecimal(normalized), Currency.getInstance(currencyCode));
    }

    public static Money cad(BigDecimal amount) {
        return new Money(amount, Currency.getInstance("CAD"));
    }

    public static Money cad(String amount) {
        return of(amount, "CAD");
    }

    public boolean isExpense() {
        return amount.signum() < 0;
    }

    public Money abs() {
        return new Money(amount.abs(), currency);
    }

    public String fingerprintComponent() {
        return amount.stripTrailingZeros().toPlainString() + "|" + currency.getCurrencyCode();
    }
}
