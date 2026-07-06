package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.IdempotencyKeyEntity;
import com.sprout.budget.adapters.persistence.jpa.IdempotencyKeyJpaRepository;
import com.sprout.budget.domain.port.IdempotencyKeyRepository;
import com.sprout.budget.domain.tenant.TenantId;
import org.springframework.stereotype.Repository;

import java.time.Instant;
import java.util.Optional;

@Repository
public class JpaIdempotencyKeyRepository implements IdempotencyKeyRepository {

    private final IdempotencyKeyJpaRepository jpaRepository;

    public JpaIdempotencyKeyRepository(IdempotencyKeyJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public Optional<String> findResponse(TenantId tenantId, String key, String endpoint) {
        return jpaRepository.findByKeyAndTenantIdAndEndpoint(key, tenantId.value(), endpoint)
                .filter(entity -> entity.getExpiresAt().isAfter(Instant.now()))
                .map(IdempotencyKeyEntity::getResponseBody);
    }

    @Override
    public void save(TenantId tenantId, String key, String endpoint, String responseBody, Instant expiresAt) {
        IdempotencyKeyEntity entity = new IdempotencyKeyEntity();
        entity.setKey(key);
        entity.setTenantId(tenantId.value());
        entity.setEndpoint(endpoint);
        entity.setResponseBody(responseBody);
        entity.setCreatedAt(Instant.now());
        entity.setExpiresAt(expiresAt);
        jpaRepository.save(entity);
    }
}
