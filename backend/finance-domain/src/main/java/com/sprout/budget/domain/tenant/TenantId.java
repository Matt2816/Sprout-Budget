package com.sprout.budget.domain.tenant;

import java.util.Objects;
import java.util.UUID;

public record TenantId(UUID value) {

    public static final TenantId BOOTSTRAP = new TenantId(UUID.fromString("00000000-0000-0000-0000-000000000001"));

    public TenantId {
        Objects.requireNonNull(value, "tenantId");
    }

    public static TenantId of(UUID value) {
        return new TenantId(value);
    }

    public static TenantId parse(String value) {
        return new TenantId(UUID.fromString(value));
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
