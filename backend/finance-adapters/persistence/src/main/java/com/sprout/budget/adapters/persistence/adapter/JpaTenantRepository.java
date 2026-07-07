package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.TenantEntity;
import com.sprout.budget.adapters.persistence.jpa.TenantJpaRepository;
import com.sprout.budget.domain.port.TenantRepository;
import com.sprout.budget.domain.tenant.TenantId;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
public class JpaTenantRepository implements TenantRepository {

    private final TenantJpaRepository tenantJpaRepository;

    public JpaTenantRepository(TenantJpaRepository tenantJpaRepository) {
        this.tenantJpaRepository = tenantJpaRepository;
    }

    @Override
    public Optional<TenantId> findById(TenantId tenantId) {
        return tenantJpaRepository.findById(tenantId.value()).map(entity -> TenantId.of(entity.getId()));
    }

    @Override
    public TenantId create(String name, String deploymentMode) {
        TenantEntity entity = new TenantEntity();
        entity.setId(UUID.randomUUID());
        entity.setName(name);
        entity.setDeploymentMode(deploymentMode);
        entity.setCreatedAt(Instant.now());
        tenantJpaRepository.save(entity);
        return TenantId.of(entity.getId());
    }
}
