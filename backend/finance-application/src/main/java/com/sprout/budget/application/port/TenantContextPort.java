package com.sprout.budget.application.port;

import com.sprout.budget.domain.tenant.TenantId;

public interface TenantContextPort {

    TenantId currentTenantId();
}
