package com.sprout.budget.adapters.persistence.tenant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.domain.tenant.TenantId;
import org.junit.jupiter.api.Test;

class TenantScopeTest {

    @Test
    void callSetsAndClearsCurrentTenant() {
        TenantId tenant = TenantId.parse("00000000-0000-0000-0000-000000000042");
        assertTrue(TenantScope.current().isEmpty());

        String result = TenantScope.call(tenant, () -> {
            assertEquals(tenant, TenantScope.current().orElseThrow());
            return "ok";
        });

        assertEquals("ok", result);
        assertTrue(TenantScope.current().isEmpty());
    }

    @Test
    void nestedCallsRestorePreviousTenant() {
        TenantId outer = TenantId.parse("00000000-0000-0000-0000-000000000001");
        TenantId inner = TenantId.parse("00000000-0000-0000-0000-000000000002");

        TenantScope.run(outer, () -> {
            assertEquals(outer, TenantScope.current().orElseThrow());
            TenantScope.run(inner, () -> assertEquals(inner, TenantScope.current().orElseThrow()));
            assertEquals(outer, TenantScope.current().orElseThrow());
        });

        assertTrue(TenantScope.current().isEmpty());
    }
}
