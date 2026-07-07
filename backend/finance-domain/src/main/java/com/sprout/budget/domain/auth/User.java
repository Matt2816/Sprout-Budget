package com.sprout.budget.domain.auth;

import java.time.Instant;

public record User(
        UserId id,
        String email,
        String displayName,
        boolean emailVerified,
        UserStatus status,
        Instant tokensValidAfter,
        Instant createdAt,
        Instant updatedAt
) {

    public User withTokensValidAfter(Instant tokensValidAfter) {
        return new User(id, email, displayName, emailVerified, status, tokensValidAfter, createdAt, updatedAt);
    }

    public User withPasswordChanged() {
        return withTokensValidAfter(Instant.now());
    }

    public User withStatus(UserStatus status) {
        return new User(id, email, displayName, emailVerified, status, tokensValidAfter, createdAt, updatedAt);
    }

    public User withEmailVerified(boolean emailVerified) {
        return new User(id, email, displayName, emailVerified, status, tokensValidAfter, createdAt, updatedAt);
    }
}
