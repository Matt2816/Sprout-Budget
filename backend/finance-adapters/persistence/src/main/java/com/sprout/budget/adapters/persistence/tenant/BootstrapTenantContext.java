package com.sprout.budget.adapters.persistence.tenant;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.tenant.TenantId;
import org.springframework.stereotype.Component;

@Component
public class BootstrapTenantContext implements TenantContextPort {

    @Override
    public TenantId currentTenantId() {
        return TenantId.BOOTSTRAP;
    }
}
