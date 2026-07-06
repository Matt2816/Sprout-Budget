package com.sprout.budget.domain.merchant;

import java.util.Objects;
import java.util.UUID;

public record MerchantRuleId(UUID value) {

    public MerchantRuleId {
        Objects.requireNonNull(value, "merchantRuleId");
    }

    public static MerchantRuleId generate() {
        return new MerchantRuleId(UUID.randomUUID());
    }

    public static MerchantRuleId of(UUID value) {
        return new MerchantRuleId(value);
    }

    public static MerchantRuleId parse(String value) {
        return new MerchantRuleId(UUID.fromString(value));
    }
}
