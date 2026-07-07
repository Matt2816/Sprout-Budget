package com.sprout.budget.domain.auth;

import java.time.Instant;

public record Identity(
        IdentityId id,
        UserId userId,
        IdentityProvider provider,
        String providerSubject,
        String passwordHash,
        Instant createdAt
) {
}
