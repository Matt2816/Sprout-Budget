package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.result.AuthTokenPair;
import java.time.Instant;

public class RefreshSessionUseCase {

    private final RefreshTokenServicePort refreshTokenService;
    private final java.time.Duration accessTokenTtl;

    public RefreshSessionUseCase(RefreshTokenServicePort refreshTokenService, java.time.Duration accessTokenTtl) {
        this.refreshTokenService = refreshTokenService;
        this.accessTokenTtl = accessTokenTtl;
    }

    public AuthTokenPair execute(String rawRefreshToken, String deviceInfo) {
        Instant now = Instant.now();
        var result = refreshTokenService.rotate(rawRefreshToken, deviceInfo, now)
                .orElseThrow(() -> new AuthException("Invalid refresh token"));

        return new AuthTokenPair(
                result.accessToken(),
                result.rawRefreshToken(),
                now.plus(accessTokenTtl),
                result.refreshExpiresAt(),
                null,
                null,
                null,
                null,
                null,
                null
        );
    }
}
