package com.sprout.budget.domain.port;

import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.tenant.TenantId;
import java.util.List;
import java.util.Optional;
import java.util.Set;

public interface TenantMembershipRepository {

    TenantMembership save(TenantMembership membership);

    Optional<TenantMembership> findByUserAndTenant(UserId userId, TenantId tenantId);

    Optional<TenantMembership> findPrimaryForUser(UserId userId);

    List<TenantMembership> findAllForUser(UserId userId);

    Set<String> findPermissionsForRole(RoleName role);
}
