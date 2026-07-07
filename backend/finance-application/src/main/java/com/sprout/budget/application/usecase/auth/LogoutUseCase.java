package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.port.UserContextPort;
import java.time.Instant;

public class LogoutUseCase {

    private final UserContextPort userContext;
    private final RefreshTokenServicePort refreshTokenService;

    public LogoutUseCase(UserContextPort userContext, RefreshTokenServicePort refreshTokenService) {
        this.userContext = userContext;
        this.refreshTokenService = refreshTokenService;
    }

    public void execute(String rawRefreshToken) {
        refreshTokenService.revoke(rawRefreshToken, Instant.now());
    }
}
