package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.MerchantRuleEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface MerchantRuleJpaRepository extends JpaRepository<MerchantRuleEntity, UUID> {

    @Query("""
            SELECT r FROM MerchantRuleEntity r
            WHERE r.enabled = true
              AND (r.tenantId IS NULL OR r.tenantId = :tenantId)
            ORDER BY r.priority ASC
            """)
    List<MerchantRuleEntity> findActiveForTenant(@Param("tenantId") UUID tenantId);

    Optional<MerchantRuleEntity> findByTenantIdAndId(UUID tenantId, UUID id);

    @Query("""
            SELECT r FROM MerchantRuleEntity r
            WHERE r.tenantId IS NULL OR r.tenantId = :tenantId
            ORDER BY r.priority ASC
            """)
    List<MerchantRuleEntity> findAllForTenant(@Param("tenantId") UUID tenantId);

    Optional<MerchantRuleEntity> findById(UUID id);
}
