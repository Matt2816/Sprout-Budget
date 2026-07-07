package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.domain.auth.RefreshToken;
import com.sprout.budget.domain.port.RefreshTokenRepository;
import java.time.Instant;
import java.util.List;

public class ListSessionsUseCase {

    private final UserContextPort userContext;
    private final RefreshTokenRepository refreshTokenRepository;

    public ListSessionsUseCase(UserContextPort userContext, RefreshTokenRepository refreshTokenRepository) {
        this.userContext = userContext;
        this.refreshTokenRepository = refreshTokenRepository;
    }

    public List<SessionView> execute() {
        var userId = userContext.currentUserId()
                .orElseThrow(() -> new AuthException("Not authenticated"));
        Instant now = Instant.now();
        return refreshTokenRepository.findActiveByUserId(userId).stream()
                .filter(token -> token.isActive(now))
                .map(token -> new SessionView(
                        token.id().value().toString(),
                        token.deviceInfo(),
                        token.issuedAt(),
                        token.expiresAt()
                ))
                .toList();
    }

    public record SessionView(String id, String deviceInfo, Instant issuedAt, Instant expiresAt) {
    }
}
