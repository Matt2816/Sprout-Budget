package com.sprout.budget.config;

import com.sprout.budget.application.port.DefaultCurrencyPort;
import org.springframework.stereotype.Component;

@Component
public class DefaultCurrencyAdapter implements DefaultCurrencyPort {

    private final CurrencyProperties currencyProperties;

    public DefaultCurrencyAdapter(CurrencyProperties currencyProperties) {
        this.currencyProperties = currencyProperties;
    }

    @Override
    public String defaultCurrencyCode() {
        return currencyProperties.normalizedDefaultCode();
    }
}
