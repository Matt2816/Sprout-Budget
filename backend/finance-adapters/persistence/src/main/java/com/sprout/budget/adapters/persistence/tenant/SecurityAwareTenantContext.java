package com.sprout.budget.adapters.persistence.tenant;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import com.sprout.budget.application.exception.UnauthorizedTenantException;
import com.sprout.budget.application.port.AuthEnforcementPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.tenant.TenantId;
import java.util.Collections;
import java.util.Optional;
import java.util.Set;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.stereotype.Component;

/**
 * Resolves tenant and user from the JWT when authenticated.
 * Falls back to bootstrap tenant only when auth is not enforced (self-host dev mode).
 */
@Component
public class SecurityAwareTenantContext implements TenantContextPort, UserContextPort {

    private static final Logger log = LoggerFactory.getLogger(SecurityAwareTenantContext.class);

    private final AuthEnforcementPort authEnforcement;

    public SecurityAwareTenantContext(AuthEnforcementPort authEnforcement) {
        this.authEnforcement = authEnforcement;
    }

    @Override
    public TenantId currentTenantId() {
        Optional<TenantId> tenantId = currentTenantIdOpt();
        if (tenantId.isPresent()) {
            return tenantId.get();
        }
        if (authEnforcement.isEnforced()) {
            throw new UnauthorizedTenantException();
        }
        log.warn("Using BOOTSTRAP tenant fallback — auth enforcement is disabled (local dev only)");
        return TenantId.BOOTSTRAP;
    }

    @Override
    public Optional<UserId> currentUserId() {
        return jwt().map(token -> UserId.parse(token.getSubject()));
    }

    @Override
    public Optional<TenantId> currentTenantIdOpt() {
        Optional<TenantId> scoped = TenantScope.current();
        if (scoped.isPresent()) {
            return scoped;
        }
        return jwt().flatMap(token -> {
            String tenantId = token.getClaimAsString("tenant_id");
            if (tenantId == null || tenantId.isBlank()) {
                return Optional.empty();
            }
            return Optional.of(TenantId.parse(tenantId));
        });
    }

    @Override
    public boolean isAuthenticated() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        return authentication != null && authentication.isAuthenticated()
                && authentication instanceof JwtAuthenticationToken;
    }

    @Override
    public boolean hasRole(RoleName role) {
        return permissions().contains("ROLE_" + role.name());
    }

    @Override
    public Set<String> permissions() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null) {
            return Collections.emptySet();
        }
        return authentication.getAuthorities().stream()
                .map(GrantedAuthority::getAuthority)
                .collect(java.util.stream.Collectors.toUnmodifiableSet());
    }

    private Optional<Jwt> jwt() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication instanceof JwtAuthenticationToken jwtAuth) {
            return Optional.of(jwtAuth.getToken());
        }
        return Optional.empty();
    }
}
