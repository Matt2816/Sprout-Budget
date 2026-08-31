package com.sprout.budget.adapters.persistence.tenant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.sprout.budget.application.exception.UnauthorizedTenantException;
import com.sprout.budget.application.port.AuthEnforcementPort;
import com.sprout.budget.domain.tenant.TenantId;
import org.junit.jupiter.api.Test;

class SecurityAwareTenantContextTest {

    @Test
    void fallsBackToBootstrapWhenAuthNotEnforced() {
        SecurityAwareTenantContext context = new SecurityAwareTenantContext(() -> false);
        assertEquals(TenantId.BOOTSTRAP, context.currentTenantId());
    }

    @Test
    void rejectsMissingTenantWhenAuthEnforced() {
        SecurityAwareTenantContext context = new SecurityAwareTenantContext(() -> true);
        assertThrows(UnauthorizedTenantException.class, context::currentTenantId);
    }
}
