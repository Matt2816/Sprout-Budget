package com.sprout.budget.domain.port;

import java.time.Instant;
import java.util.Optional;

public interface OAuthStateRepository {

    void save(String stateHash, String codeVerifier, String redirectTarget, Instant expiresAt);

    Optional<OAuthStateRecord> consumeIfValid(String rawState);

    record OAuthStateRecord(String codeVerifier, String redirectTarget) {
    }
}
