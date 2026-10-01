package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.IdempotencyKeyEntity;
import com.sprout.budget.adapters.persistence.jpa.IdempotencyKeyJpaRepository;
import com.sprout.budget.domain.port.IdempotencyKeyRepository;
import com.sprout.budget.domain.tenant.TenantId;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Optional;

@Repository
public class JpaIdempotencyKeyRepository implements IdempotencyKeyRepository {

    private final IdempotencyKeyJpaRepository jpaRepository;

    @PersistenceContext
    private EntityManager entityManager;

    public JpaIdempotencyKeyRepository(IdempotencyKeyJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<String> findResponse(TenantId tenantId, String key, String endpoint) {
        applyTenantRls(tenantId);
        return jpaRepository.findByKeyAndTenantIdAndEndpoint(key, tenantId.value(), endpoint)
                .filter(entity -> entity.getExpiresAt().isAfter(Instant.now()))
                .map(IdempotencyKeyEntity::getResponseBody);
    }

    @Override
    @Transactional
    public void save(TenantId tenantId, String key, String endpoint, String responseBody, Instant expiresAt) {
        applyTenantRls(tenantId);
        IdempotencyKeyEntity entity = new IdempotencyKeyEntity();
        entity.setKey(key);
        entity.setTenantId(tenantId.value());
        entity.setEndpoint(endpoint);
        entity.setResponseBody(responseBody);
        entity.setCreatedAt(Instant.now());
        entity.setExpiresAt(expiresAt);
        jpaRepository.save(entity);
    }

    private void applyTenantRls(TenantId tenantId) {
        entityManager.createNativeQuery("SELECT set_config('app.current_tenant_id', :tenantId, true)")
                .setParameter("tenantId", tenantId.value().toString())
                .getSingleResult();
    }
}
