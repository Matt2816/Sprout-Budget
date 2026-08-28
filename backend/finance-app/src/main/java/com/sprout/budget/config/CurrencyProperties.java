package com.sprout.budget.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.Locale;

@ConfigurationProperties(prefix = "sprout.currency")
public class CurrencyProperties {

    private String defaultCode = "CAD";

    public String getDefault() {
        return defaultCode;
    }

    public void setDefault(String defaultCode) {
        this.defaultCode = defaultCode;
    }

    public String normalizedDefaultCode() {
        if (defaultCode == null || defaultCode.isBlank()) {
            return "CAD";
        }
        return defaultCode.trim().toUpperCase(Locale.ROOT);
    }
}
