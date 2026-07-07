package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.UserTenantEntity;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserTenantJpaRepository extends JpaRepository<UserTenantEntity, UserTenantEntity.Key> {

    Optional<UserTenantEntity> findByUserIdAndTenantId(UUID userId, UUID tenantId);

    List<UserTenantEntity> findByUserId(UUID userId);

    @Query("SELECT ut FROM UserTenantEntity ut WHERE ut.userId = :userId ORDER BY ut.createdAt ASC")
    Optional<UserTenantEntity> findPrimaryForUser(@Param("userId") UUID userId);
}
