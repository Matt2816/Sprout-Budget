package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.SetupTokenEntity;
import com.sprout.budget.adapters.persistence.jpa.SetupTokenJpaRepository;
import com.sprout.budget.domain.port.SetupTokenRepository;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.HexFormat;
import java.util.UUID;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

@Repository
public class JpaSetupTokenRepository implements SetupTokenRepository {

    private final SetupTokenJpaRepository jpaRepository;

    public JpaSetupTokenRepository(SetupTokenJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public boolean hasUnusedToken() {
        return jpaRepository.hasUnusedToken();
    }

    @Override
    public void saveTokenHash(String tokenHash, Instant expiresAt) {
        SetupTokenEntity entity = new SetupTokenEntity();
        entity.setId(UUID.randomUUID());
        entity.setTokenHash(tokenHash);
        entity.setExpiresAt(expiresAt);
        entity.setCreatedAt(Instant.now());
        jpaRepository.save(entity);
    }

    @Override
    public boolean isValidUnusedToken(String rawToken) {
        return jpaRepository.findByTokenHashAndUsedAtIsNull(sha256(rawToken))
                .filter(entity -> entity.getExpiresAt().isAfter(Instant.now()))
                .isPresent();
    }

    @Override
    @Transactional
    public boolean consumeIfValid(String rawToken) {
        return jpaRepository.findByTokenHashAndUsedAtIsNull(sha256(rawToken))
                .filter(entity -> entity.getExpiresAt().isAfter(Instant.now()))
                .map(entity -> {
                    entity.setUsedAt(Instant.now());
                    jpaRepository.save(entity);
                    return true;
                })
                .orElse(false);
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
