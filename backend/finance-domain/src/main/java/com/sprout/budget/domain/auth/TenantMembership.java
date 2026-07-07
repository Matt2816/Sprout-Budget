package com.sprout.budget.domain.auth;

import com.sprout.budget.domain.tenant.TenantId;
import java.time.Instant;
import java.util.Set;

public record TenantMembership(
        UserId userId,
        TenantId tenantId,
        RoleName role,
        Instant createdAt
) {
}
