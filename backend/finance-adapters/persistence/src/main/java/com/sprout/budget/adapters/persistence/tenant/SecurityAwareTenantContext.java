package com.sprout.budget.adapters.persistence.tenant;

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
        return TenantId.BOOTSTRAP;
    }

    @Override
    public Optional<UserId> currentUserId() {
        return jwt().map(token -> UserId.parse(token.getSubject()));
    }

    @Override
    public Optional<TenantId> currentTenantIdOpt() {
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
