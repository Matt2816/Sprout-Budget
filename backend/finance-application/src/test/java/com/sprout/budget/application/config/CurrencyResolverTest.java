package com.sprout.budget.application.config;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.sprout.budget.application.port.DefaultCurrencyPort;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class CurrencyResolverTest {

    @Test
    void usesConfiguredDefaultWhenCurrencyMissing() {
        var resolver = new CurrencyResolver(() -> "EUR");

        assertEquals("EUR", resolver.resolve(null));
        assertEquals("EUR", resolver.resolve("  "));
        assertEquals("GBP", resolver.resolve("gbp"));
        assertEquals("EUR", resolver.toMoney(BigDecimal.TEN, null).currency().getCurrencyCode());
    }
}
