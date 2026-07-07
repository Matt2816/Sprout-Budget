package com.sprout.budget.domain.port;

import com.sprout.budget.domain.tenant.TenantId;
import java.util.Optional;

public interface TenantRepository {

    Optional<TenantId> findById(TenantId tenantId);

    TenantId create(String name, String deploymentMode);
}
