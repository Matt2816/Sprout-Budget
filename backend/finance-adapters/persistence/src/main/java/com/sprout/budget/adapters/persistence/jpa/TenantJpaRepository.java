package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.TenantEntity;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TenantJpaRepository extends JpaRepository<TenantEntity, UUID> {
}
