package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.AuthExchangeCodeEntity;
import com.sprout.budget.adapters.persistence.jpa.AuthExchangeCodeJpaRepository;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.port.AuthExchangeCodeRepository;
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
public class JpaAuthExchangeCodeRepository implements AuthExchangeCodeRepository {

    private final AuthExchangeCodeJpaRepository jpaRepository;

    public JpaAuthExchangeCodeRepository(AuthExchangeCodeJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public void save(UserId userId, String codeHash, Instant expiresAt) {
        AuthExchangeCodeEntity entity = new AuthExchangeCodeEntity();
        entity.setId(UUID.randomUUID());
        entity.setUserId(userId.value());
        entity.setCodeHash(codeHash);
        entity.setExpiresAt(expiresAt);
        entity.setCreatedAt(Instant.now());
        jpaRepository.save(entity);
    }

    @Override
    @Transactional
    public Optional<UserId> consumeIfValid(String rawCode) {
        return jpaRepository.findByCodeHashAndConsumedAtIsNull(sha256(rawCode))
                .filter(entity -> entity.getExpiresAt().isAfter(Instant.now()))
                .map(entity -> {
                    entity.setConsumedAt(Instant.now());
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
