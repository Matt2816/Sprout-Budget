package com.sprout.budget.domain.port;

import java.time.Instant;
import java.util.Optional;

public interface SetupTokenRepository {

    boolean hasUnusedToken();

    void saveTokenHash(String tokenHash, Instant expiresAt);

    boolean consumeIfValid(String rawToken);

    boolean isValidUnusedToken(String rawToken);
}
