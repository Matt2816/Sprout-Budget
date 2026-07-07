package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.domain.auth.RefreshTokenId;
import com.sprout.budget.domain.port.RefreshTokenRepository;
import java.util.UUID;

public class RevokeSessionUseCase {

    private final UserContextPort userContext;
    private final RefreshTokenRepository refreshTokenRepository;

    public RevokeSessionUseCase(UserContextPort userContext, RefreshTokenRepository refreshTokenRepository) {
        this.userContext = userContext;
        this.refreshTokenRepository = refreshTokenRepository;
    }

    public void execute(String sessionId) {
        var userId = userContext.currentUserId()
                .orElseThrow(() -> new AuthException("Not authenticated"));
        var tokens = refreshTokenRepository.findActiveByUserId(userId);
        UUID sessionUuid = UUID.fromString(sessionId);
        boolean owned = tokens.stream().anyMatch(t -> t.id().value().equals(sessionUuid));
        if (!owned) {
            throw new AuthException("Session not found");
        }
        refreshTokenRepository.revokeById(RefreshTokenId.of(sessionUuid));
    }
}
