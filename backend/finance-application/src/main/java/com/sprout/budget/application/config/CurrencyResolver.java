package com.sprout.budget.application.config;

import com.sprout.budget.application.port.DefaultCurrencyPort;
import com.sprout.budget.domain.transaction.Money;

import java.math.BigDecimal;
import java.util.Currency;
import java.util.Locale;

public final class CurrencyResolver {

    private final DefaultCurrencyPort defaultCurrencyPort;

    public CurrencyResolver(DefaultCurrencyPort defaultCurrencyPort) {
        this.defaultCurrencyPort = defaultCurrencyPort;
    }

    public String resolve(String currency) {
        if (currency == null || currency.isBlank()) {
            return defaultCurrencyPort.defaultCurrencyCode();
        }
        return currency.trim().toUpperCase(Locale.ROOT);
    }

    public Money toMoney(BigDecimal amount, String currency) {
        return new Money(amount, Currency.getInstance(resolve(currency)));
    }
}
