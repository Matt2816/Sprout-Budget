package com.sprout.budget.domain.transaction;

import java.util.Objects;

public record MerchantName(String raw, String normalized) {

    public MerchantName {
        Objects.requireNonNull(raw, "raw");
        Objects.requireNonNull(normalized, "normalized");
    }

    public static MerchantName of(String raw, String normalized) {
        return new MerchantName(raw.trim(), normalized.trim());
    }

    public static MerchantName fromRaw(String raw, String normalizedForm) {
        if (raw == null || raw.isBlank()) {
            throw new IllegalArgumentException("Merchant name cannot be blank");
        }
        return new MerchantName(raw.trim(), normalizedForm);
    }
}
