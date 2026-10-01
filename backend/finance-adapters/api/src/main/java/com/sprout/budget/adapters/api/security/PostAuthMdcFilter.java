package com.sprout.budget.adapters.api.security;

import com.sprout.budget.adapters.api.logging.ApiLogging;
import com.sprout.budget.adapters.api.logging.TenantMdcSupport;
import com.sprout.budget.application.port.AuthEnforcementPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.port.UserContextPort;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Populates MDC with tenant/user after Spring Security has authenticated the request.
 */
@Component
@Order(Ordered.LOWEST_PRECEDENCE - 10)
public class PostAuthMdcFilter extends OncePerRequestFilter {

    private static final Logger log = LoggerFactory.getLogger(PostAuthMdcFilter.class);

    public static final String MDC_USER_ID = "userId";

    private final TenantContextPort tenantContext;
    private final UserContextPort userContext;
    private final AuthEnforcementPort authEnforcement;

    public PostAuthMdcFilter(
            TenantContextPort tenantContext,
            UserContextPort userContext,
            AuthEnforcementPort authEnforcement
    ) {
        this.tenantContext = tenantContext;
        this.userContext = userContext;
        this.authEnforcement = authEnforcement;
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain
    ) throws ServletException, IOException {
        TenantMdcSupport.apply(tenantContext, userContext, authEnforcement, request, log);
        userContext.currentUserId()
                .ifPresent(userId -> org.slf4j.MDC.put(MDC_USER_ID, userId.value().toString()));
        try {
            filterChain.doFilter(request, response);
        } finally {
            org.slf4j.MDC.remove(MDC_USER_ID);
        }
    }
}
