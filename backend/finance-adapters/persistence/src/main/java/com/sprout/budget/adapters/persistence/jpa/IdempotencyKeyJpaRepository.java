package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.IdempotencyKeyEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface IdempotencyKeyJpaRepository extends JpaRepository<IdempotencyKeyEntity, IdempotencyKeyEntity.Key> {

    Optional<IdempotencyKeyEntity> findByKeyAndTenantIdAndEndpoint(
            String key,
            java.util.UUID tenantId,
            String endpoint
    );
}
