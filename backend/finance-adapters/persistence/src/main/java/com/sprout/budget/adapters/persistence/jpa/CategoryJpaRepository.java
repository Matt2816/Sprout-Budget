package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.CategoryEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface CategoryJpaRepository extends JpaRepository<CategoryEntity, UUID> {

    List<CategoryEntity> findByTenantIdOrderBySortOrderAsc(UUID tenantId);

    Optional<CategoryEntity> findByTenantIdAndId(UUID tenantId, UUID id);

    Optional<CategoryEntity> findByTenantIdAndSlug(UUID tenantId, String slug);

    Optional<CategoryEntity> findByTenantIdAndNameIgnoreCase(UUID tenantId, String name);

    long deleteByTenantIdAndId(UUID tenantId, UUID id);
}
