package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.AccessTokenIssuerPort;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.result.AuthTokenPair;
import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.tenant.TenantId;
import java.time.Instant;
import java.util.Set;

public class AuthTokenSupport {

    private AuthTokenSupport() {
    }

    public static AuthTokenPair issueForUser(
            User user,
            TenantId tenantId,
            RoleName role,
            TenantMembershipRepository tenantMembershipRepository,
            AccessTokenIssuerPort accessTokenIssuer,
            RefreshTokenServicePort refreshTokenService,
            String deviceInfo,
            Instant now,
            java.time.Duration accessTokenTtl,
            java.time.Duration refreshTokenTtl
    ) {
        if (user.status() != UserStatus.ACTIVE) {
            throw new AuthException("Account is not active. Verify your email before signing in.");
        }
        Set<String> permissions = tenantMembershipRepository.findPermissionsForRole(role);
        String accessToken = accessTokenIssuer.issue(user, tenantId, role, permissions);
        var refresh = refreshTokenService.issue(user.id(), deviceInfo, now);
        return new AuthTokenPair(
                accessToken,
                refresh.rawToken(),
                now.plus(accessTokenTtl),
                refresh.expiresAt(),
                user.id().value().toString(),
                tenantId.value().toString(),
                user.email(),
                user.displayName(),
                role,
                permissions
        );
    }

    public static AuthTokenPair issueForMembership(
            User user,
            TenantMembership membership,
            TenantMembershipRepository tenantMembershipRepository,
            AccessTokenIssuerPort accessTokenIssuer,
            RefreshTokenServicePort refreshTokenService,
            String deviceInfo,
            Instant now,
            java.time.Duration accessTokenTtl,
            java.time.Duration refreshTokenTtl
    ) {
        return issueForUser(
                user,
                membership.tenantId(),
                membership.role(),
                tenantMembershipRepository,
                accessTokenIssuer,
                refreshTokenService,
                deviceInfo,
                now,
                accessTokenTtl,
                refreshTokenTtl
        );
    }
}
