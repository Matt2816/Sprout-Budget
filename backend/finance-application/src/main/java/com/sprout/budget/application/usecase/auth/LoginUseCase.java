package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.command.LoginCommand;
import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.AccessTokenIssuerPort;
import com.sprout.budget.application.port.PasswordHasherPort;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.result.AuthTokenPair;
import com.sprout.budget.domain.auth.Identity;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.port.IdentityRepository;
import com.sprout.budget.domain.port.LoginAuditRepository;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.port.UserRepository;
import java.time.Instant;
import java.util.Locale;

public class LoginUseCase {

    private final UserRepository userRepository;
    private final IdentityRepository identityRepository;
    private final TenantMembershipRepository tenantMembershipRepository;
    private final PasswordHasherPort passwordHasher;
    private final AccessTokenIssuerPort accessTokenIssuer;
    private final RefreshTokenServicePort refreshTokenService;
    private final LoginAuditRepository loginAuditRepository;
    private final java.time.Duration accessTokenTtl;
    private final java.time.Duration refreshTokenTtl;

    public LoginUseCase(
            UserRepository userRepository,
            IdentityRepository identityRepository,
            TenantMembershipRepository tenantMembershipRepository,
            PasswordHasherPort passwordHasher,
            AccessTokenIssuerPort accessTokenIssuer,
            RefreshTokenServicePort refreshTokenService,
            LoginAuditRepository loginAuditRepository,
            java.time.Duration accessTokenTtl,
            java.time.Duration refreshTokenTtl
    ) {
        this.userRepository = userRepository;
        this.identityRepository = identityRepository;
        this.tenantMembershipRepository = tenantMembershipRepository;
        this.passwordHasher = passwordHasher;
        this.accessTokenIssuer = accessTokenIssuer;
        this.refreshTokenService = refreshTokenService;
        this.loginAuditRepository = loginAuditRepository;
        this.accessTokenTtl = accessTokenTtl;
        this.refreshTokenTtl = refreshTokenTtl;
    }

    public AuthTokenPair execute(LoginCommand command) {
        String email = command.email() == null ? "" : command.email().trim().toLowerCase(Locale.ROOT);
        Instant now = Instant.now();

        Identity identity = identityRepository.findLocalByEmail(email).orElse(null);
        if (identity == null || identity.passwordHash() == null
                || !passwordHasher.matches(command.password(), identity.passwordHash())) {
            loginAuditRepository.record(null, email, "LOGIN", command.ipAddress(), command.userAgent(), false);
            throw new AuthException("Invalid email or password");
        }

        User user = userRepository.findById(identity.userId())
                .orElseThrow(() -> new AuthException("Invalid email or password"));

        if (user.status() != UserStatus.ACTIVE) {
            loginAuditRepository.record(user.id(), email, "LOGIN", command.ipAddress(), command.userAgent(), false);
            throw new AuthException("Invalid email or password");
        }

        TenantMembership membership = tenantMembershipRepository.findPrimaryForUser(user.id())
                .orElseThrow(() -> new AuthException("Invalid email or password"));

        loginAuditRepository.record(user.id(), email, "LOGIN", command.ipAddress(), command.userAgent(), true);

        return AuthTokenSupport.issueForUser(
                user,
                membership.tenantId(),
                membership.role(),
                tenantMembershipRepository,
                accessTokenIssuer,
                refreshTokenService,
                command.deviceInfo(),
                now,
                accessTokenTtl,
                refreshTokenTtl
        );
    }
}
