package com.sprout.budget.adapters.api.logging;

import com.sprout.budget.application.port.AuthEnforcementPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.port.UserContextPort;
import jakarta.servlet.http.HttpServletRequest;
import org.slf4j.Logger;

/**
 * Populates tenant MDC after authentication and logs when tenant context is missing
 * on requests that require it.
 */
public final class TenantMdcSupport {

    private TenantMdcSupport() {
    }

    public static void apply(
            TenantContextPort tenantContext,
            UserContextPort userContext,
            AuthEnforcementPort authEnforcement,
            HttpServletRequest request,
            Logger log
    ) {
        tenantContext.currentTenantIdOpt().ifPresentOrElse(
                tenantId -> ApiLogging.putTenantId(tenantId.value().toString()),
                () -> logMissingTenant(userContext, authEnforcement, request, log)
        );
    }

    private static void logMissingTenant(
            UserContextPort userContext,
            AuthEnforcementPort authEnforcement,
            HttpServletRequest request,
            Logger log
    ) {
        if (!authEnforcement.isEnforced()) {
            return;
        }
        if (!requiresTenantContext(request)) {
            return;
        }
        if (userContext.isAuthenticated()) {
            log.warn(
                    "Authenticated request missing tenant_id claim method={} path={}",
                    request.getMethod(),
                    request.getRequestURI()
            );
            return;
        }
        log.warn(
                "Request missing tenant context method={} path={}",
                request.getMethod(),
                request.getRequestURI()
        );
    }

    static boolean requiresTenantContext(HttpServletRequest request) {
        String path = request.getRequestURI();
        return path.startsWith("/api/v1/") && !path.startsWith("/api/v1/auth/");
    }
}
