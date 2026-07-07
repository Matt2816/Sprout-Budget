package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.AccessTokenIssuerPort;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.result.AuthTokenPair;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.port.AuthExchangeCodeRepository;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.port.UserRepository;
import java.time.Instant;

public class ExchangeAuthCodeUseCase {

    private final AuthExchangeCodeRepository authExchangeCodeRepository;
    private final UserRepository userRepository;
    private final TenantMembershipRepository tenantMembershipRepository;
    private final AccessTokenIssuerPort accessTokenIssuer;
    private final RefreshTokenServicePort refreshTokenService;
    private final java.time.Duration accessTokenTtl;
    private final java.time.Duration refreshTokenTtl;

    public ExchangeAuthCodeUseCase(
            AuthExchangeCodeRepository authExchangeCodeRepository,
            UserRepository userRepository,
            TenantMembershipRepository tenantMembershipRepository,
            AccessTokenIssuerPort accessTokenIssuer,
            RefreshTokenServicePort refreshTokenService,
            java.time.Duration accessTokenTtl,
            java.time.Duration refreshTokenTtl
    ) {
        this.authExchangeCodeRepository = authExchangeCodeRepository;
        this.userRepository = userRepository;
        this.tenantMembershipRepository = tenantMembershipRepository;
        this.accessTokenIssuer = accessTokenIssuer;
        this.refreshTokenService = refreshTokenService;
        this.accessTokenTtl = accessTokenTtl;
        this.refreshTokenTtl = refreshTokenTtl;
    }

    public AuthTokenPair execute(String rawCode, String deviceInfo) {
        var userId = authExchangeCodeRepository.consumeIfValid(rawCode)
                .orElseThrow(() -> new AuthException("Invalid exchange code"));

        User user = userRepository.findById(userId)
                .orElseThrow(() -> new AuthException("Invalid exchange code"));

        TenantMembership membership = tenantMembershipRepository.findPrimaryForUser(userId)
                .orElseThrow(() -> new AuthException("Invalid exchange code"));

        return AuthTokenSupport.issueForMembership(
                user,
                membership,
                tenantMembershipRepository,
                accessTokenIssuer,
                refreshTokenService,
                deviceInfo,
                Instant.now(),
                accessTokenTtl,
                refreshTokenTtl
        );
    }
}
