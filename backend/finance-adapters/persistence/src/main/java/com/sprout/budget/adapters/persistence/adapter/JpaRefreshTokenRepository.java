package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.RefreshTokenJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.AuthPersistenceMapper;
import com.sprout.budget.domain.auth.RefreshToken;
import com.sprout.budget.domain.auth.RefreshTokenId;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.port.RefreshTokenRepository;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

@Repository
public class JpaRefreshTokenRepository implements RefreshTokenRepository {

    private final RefreshTokenJpaRepository jpaRepository;

    public JpaRefreshTokenRepository(RefreshTokenJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public RefreshToken save(RefreshToken token) {
        return AuthPersistenceMapper.toDomain(jpaRepository.save(AuthPersistenceMapper.toEntity(token)));
    }

    @Override
    public Optional<RefreshToken> findByTokenHash(String tokenHash) {
        return jpaRepository.findByTokenHash(tokenHash).map(AuthPersistenceMapper::toDomain);
    }

    @Override
    public Optional<RefreshToken> findByTokenHashForUpdate(String tokenHash) {
        return jpaRepository.findByTokenHashForUpdate(tokenHash).map(AuthPersistenceMapper::toDomain);
    }

    @Override
    public List<RefreshToken> findActiveByUserId(UserId userId) {
        return jpaRepository.findActiveByUserId(userId.value(), Instant.now()).stream()
                .map(AuthPersistenceMapper::toDomain)
                .toList();
    }

    @Override
    @Transactional
    public void revokeFamily(UUID familyId) {
        jpaRepository.revokeFamily(familyId, Instant.now());
    }

    @Override
    @Transactional
    public void revokeAllForUser(UserId userId, Instant revokedAt) {
        jpaRepository.revokeAllForUser(userId.value(), revokedAt);
    }

    @Override
    @Transactional
    public void revokeById(RefreshTokenId id) {
        jpaRepository.findById(id.value()).ifPresent(entity -> {
            entity.setRevokedAt(Instant.now());
            jpaRepository.save(entity);
        });
    }
}
