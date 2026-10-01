package com.sprout.budget.domain.port;

import com.sprout.budget.domain.auth.RefreshToken;
import com.sprout.budget.domain.auth.RefreshTokenId;
import com.sprout.budget.domain.auth.UserId;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface RefreshTokenRepository {

    RefreshToken save(RefreshToken token);

    Optional<RefreshToken> findByTokenHash(String tokenHash);

    Optional<RefreshToken> findByTokenHashForUpdate(String tokenHash);

    List<RefreshToken> findActiveByUserId(UserId userId);

    void revokeFamily(UUID familyId);

    void revokeAllForUser(UserId userId, Instant revokedAt);

    void revokeById(RefreshTokenId id);
}
