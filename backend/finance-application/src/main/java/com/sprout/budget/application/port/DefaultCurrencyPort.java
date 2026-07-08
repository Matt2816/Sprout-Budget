package com.sprout.budget.application.port;

/**
 * Deployment-wide default ISO 4217 currency when a request omits {@code currency}.
 */
public interface DefaultCurrencyPort {

    String defaultCurrencyCode();
}
