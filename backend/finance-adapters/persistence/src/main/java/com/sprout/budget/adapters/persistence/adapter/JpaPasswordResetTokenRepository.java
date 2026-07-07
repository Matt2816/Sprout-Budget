package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.PasswordResetTokenEntity;
import com.sprout.budget.adapters.persistence.jpa.PasswordResetTokenJpaRepository;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.port.PasswordResetTokenRepository;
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
public class JpaPasswordResetTokenRepository implements PasswordResetTokenRepository {

    private final PasswordResetTokenJpaRepository jpaRepository;

    public JpaPasswordResetTokenRepository(PasswordResetTokenJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public void save(UserId userId, String tokenHash, Instant expiresAt) {
        PasswordResetTokenEntity entity = new PasswordResetTokenEntity();
        entity.setId(UUID.randomUUID());
        entity.setUserId(userId.value());
        entity.setTokenHash(tokenHash);
        entity.setExpiresAt(expiresAt);
        jpaRepository.save(entity);
    }

    @Override
    @Transactional
    public Optional<UserId> consumeIfValid(String rawToken) {
        return jpaRepository.findByTokenHashAndUsedAtIsNull(sha256(rawToken))
                .filter(entity -> entity.getExpiresAt().isAfter(Instant.now()))
                .map(entity -> {
                    entity.setUsedAt(Instant.now());
                    jpaRepository.save(entity);
                    return UserId.of(entity.getUserId());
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
