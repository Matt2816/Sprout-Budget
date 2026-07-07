package com.sprout.budget.domain.auth;

import java.time.Instant;
import java.util.Objects;
import java.util.UUID;

public record IdentityId(UUID value) {

    public IdentityId {
        Objects.requireNonNull(value, "identityId");
    }

    public static IdentityId generate() {
        return new IdentityId(UUID.randomUUID());
    }

    public static IdentityId of(UUID value) {
        return new IdentityId(value);
    }
}
