package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.port.UserRepository;
import java.time.Instant;

public class LogoutAllUseCase {

    private final UserContextPort userContext;
    private final UserRepository userRepository;
    private final RefreshTokenServicePort refreshTokenService;

    public LogoutAllUseCase(
            UserContextPort userContext,
            UserRepository userRepository,
            RefreshTokenServicePort refreshTokenService
    ) {
        this.userContext = userContext;
        this.userRepository = userRepository;
        this.refreshTokenService = refreshTokenService;
    }

    public void execute() {
        UserId userId = userContext.currentUserId()
                .orElseThrow(() -> new AuthException("Not authenticated"));
        Instant now = Instant.now();
        userRepository.findById(userId).ifPresent(user -> userRepository.save(user.withTokensValidAfter(now)));
        refreshTokenService.revokeAll(userId, now);
    }
}
