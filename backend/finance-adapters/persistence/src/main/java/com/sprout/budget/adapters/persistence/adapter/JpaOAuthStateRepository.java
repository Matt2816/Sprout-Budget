package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.OAuthStateEntity;
import com.sprout.budget.adapters.persistence.jpa.OAuthStateJpaRepository;
import com.sprout.budget.domain.port.OAuthStateRepository;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

@Repository
public class JpaOAuthStateRepository implements OAuthStateRepository {

    private final OAuthStateJpaRepository jpaRepository;

    public JpaOAuthStateRepository(OAuthStateJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public void save(String stateHash, String codeVerifier, String redirectTarget, Instant expiresAt) {
        OAuthStateEntity entity = new OAuthStateEntity();
        entity.setId(UUID.randomUUID());
        entity.setStateHash(stateHash);
        entity.setCodeVerifier(codeVerifier);
        entity.setRedirectTarget(redirectTarget);
        entity.setExpiresAt(expiresAt);
        entity.setCreatedAt(Instant.now());
        jpaRepository.save(entity);
    }

    @Override
    @Transactional
    public Optional<OAuthStateRecord> consumeIfValid(String rawState) {
        return jpaRepository.findByStateHashAndConsumedAtIsNull(sha256(rawState))
                .filter(entity -> entity.getExpiresAt().isAfter(Instant.now()))
                .map(entity -> {
                    entity.setConsumedAt(Instant.now());
                    jpaRepository.save(entity);
                    return new OAuthStateRecord(entity.getCodeVerifier(), entity.getRedirectTarget());
                });
    }

    private static String sha256(String value) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
