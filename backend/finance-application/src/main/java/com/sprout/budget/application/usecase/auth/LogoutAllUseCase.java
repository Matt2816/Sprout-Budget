package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.domain.auth.UserId;
import java.time.Instant;

public class LogoutAllUseCase {

    private final UserContextPort userContext;
    private final RefreshTokenServicePort refreshTokenService;

    public LogoutAllUseCase(UserContextPort userContext, RefreshTokenServicePort refreshTokenService) {
        this.userContext = userContext;
        this.refreshTokenService = refreshTokenService;
    }

    public void execute() {
        UserId userId = userContext.currentUserId()
                .orElseThrow(() -> new AuthException("Not authenticated"));
        refreshTokenService.revokeAll(userId, Instant.now());
    }
}
