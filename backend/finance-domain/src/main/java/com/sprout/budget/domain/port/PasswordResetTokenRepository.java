package com.sprout.budget.domain.port;

import com.sprout.budget.domain.auth.UserId;
import java.time.Instant;
import java.util.Optional;

public interface PasswordResetTokenRepository {

    void save(UserId userId, String tokenHash, Instant expiresAt);

    Optional<UserId> consumeIfValid(String rawToken);
}
