package com.sprout.budget.application.port;

import com.sprout.budget.domain.tenant.TenantId;
import java.util.Optional;

public interface TenantContextPort {

    TenantId currentTenantId();

    default Optional<TenantId> currentTenantIdOpt() {
        return Optional.of(currentTenantId());
    }
}
