package com.sprout.budget.application.port;

import com.sprout.budget.domain.auth.UserId;
import java.time.Instant;
import java.util.Optional;

public interface RefreshTokenServicePort {

    IssuedRefreshToken issue(UserId userId, String deviceInfo, Instant now);

    Optional<RotationResult> rotate(String rawToken, String deviceInfo, Instant now);

    void revoke(String rawToken, Instant now);

    void revokeAll(UserId userId, Instant now);

    record IssuedRefreshToken(String rawToken, Instant expiresAt) {
    }

    record RotationResult(String accessToken, String rawRefreshToken, Instant refreshExpiresAt) {
    }
}
