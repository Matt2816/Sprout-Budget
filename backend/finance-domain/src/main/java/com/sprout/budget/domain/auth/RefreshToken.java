package com.sprout.budget.domain.auth;

import java.time.Instant;
import java.util.UUID;

public record RefreshToken(
        RefreshTokenId id,
        UserId userId,
        UUID familyId,
        String tokenHash,
        String deviceInfo,
        Instant issuedAt,
        Instant expiresAt,
        Instant revokedAt
) {

    public boolean isActive(Instant now) {
        return revokedAt == null && expiresAt.isAfter(now);
    }

    public RefreshToken revoke(Instant revokedAt) {
        return new RefreshToken(id, userId, familyId, tokenHash, deviceInfo, issuedAt, expiresAt, revokedAt);
    }
}
