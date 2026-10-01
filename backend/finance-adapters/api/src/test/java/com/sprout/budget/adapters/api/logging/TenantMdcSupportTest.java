package com.sprout.budget.adapters.api.logging;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.sprout.budget.application.port.AuthEnforcementPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.domain.tenant.TenantId;
import jakarta.servlet.http.HttpServletRequest;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.slf4j.Logger;

class TenantMdcSupportTest {

    @Test
    void requiresTenantContextForFinanceEndpointsOnly() {
        HttpServletRequest finance = mock(HttpServletRequest.class);
        when(finance.getRequestURI()).thenReturn("/api/v1/transactions");

        HttpServletRequest auth = mock(HttpServletRequest.class);
        when(auth.getRequestURI()).thenReturn("/api/v1/auth/login");

        assertTrue(TenantMdcSupport.requiresTenantContext(finance));
        assertFalse(TenantMdcSupport.requiresTenantContext(auth));
    }

    @Test
    void applyPopulatesMdcWhenTenantPresent() {
        TenantContextPort tenantContext = mock(TenantContextPort.class);
        UserContextPort userContext = mock(UserContextPort.class);
        AuthEnforcementPort authEnforcement = mock(AuthEnforcementPort.class);
        HttpServletRequest request = mock(HttpServletRequest.class);
        Logger logger = mock(Logger.class);

        when(tenantContext.currentTenantIdOpt())
                .thenReturn(Optional.of(TenantId.parse("00000000-0000-0000-0000-000000000001")));

        TenantMdcSupport.apply(tenantContext, userContext, authEnforcement, request, logger);

        verify(logger, never()).warn(anyString(), any(), any());
    }

    @Test
    void applyWarnsWhenAuthenticatedWithoutTenantOnFinanceEndpoint() {
        TenantContextPort tenantContext = mock(TenantContextPort.class);
        UserContextPort userContext = mock(UserContextPort.class);
        AuthEnforcementPort authEnforcement = mock(AuthEnforcementPort.class);
        HttpServletRequest request = mock(HttpServletRequest.class);
        Logger logger = mock(Logger.class);

        when(tenantContext.currentTenantIdOpt()).thenReturn(Optional.empty());
        when(authEnforcement.isEnforced()).thenReturn(true);
        when(userContext.isAuthenticated()).thenReturn(true);
        when(request.getMethod()).thenReturn("GET");
        when(request.getRequestURI()).thenReturn("/api/v1/transactions");

        TenantMdcSupport.apply(tenantContext, userContext, authEnforcement, request, logger);

        verify(logger).warn(
                "Authenticated request missing tenant_id claim method={} path={}",
                "GET",
                "/api/v1/transactions"
        );
    }

    @Test
    void applySkipsWarningForPublicAuthEndpoints() {
        TenantContextPort tenantContext = mock(TenantContextPort.class);
        UserContextPort userContext = mock(UserContextPort.class);
        AuthEnforcementPort authEnforcement = mock(AuthEnforcementPort.class);
        HttpServletRequest request = mock(HttpServletRequest.class);
        Logger logger = mock(Logger.class);

        when(tenantContext.currentTenantIdOpt()).thenReturn(Optional.empty());
        when(authEnforcement.isEnforced()).thenReturn(true);
        when(userContext.isAuthenticated()).thenReturn(false);
        when(request.getRequestURI()).thenReturn("/api/v1/auth/login");

        TenantMdcSupport.apply(tenantContext, userContext, authEnforcement, request, logger);

        verify(logger, never()).warn(
                "Request missing tenant context method={} path={}",
                request.getMethod(),
                request.getRequestURI()
        );
        verify(logger, never()).warn(
                "Authenticated request missing tenant_id claim method={} path={}",
                request.getMethod(),
                request.getRequestURI()
        );
    }
}
