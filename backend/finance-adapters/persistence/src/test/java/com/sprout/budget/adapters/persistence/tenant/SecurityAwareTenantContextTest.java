package com.sprout.budget.adapters.persistence.tenant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.application.exception.UnauthorizedTenantException;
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

    @Test
    void usesTenantScopeOverrideWhenAuthEnforced() {
        SecurityAwareTenantContext context = new SecurityAwareTenantContext(() -> true);
        TenantId jobTenant = TenantId.parse("00000000-0000-0000-0000-000000000099");

        TenantScope.run(jobTenant, () -> assertEquals(jobTenant, context.currentTenantId()));
        assertTrue(context.currentTenantIdOpt().isEmpty());
        assertThrows(UnauthorizedTenantException.class, context::currentTenantId);
    }
}
