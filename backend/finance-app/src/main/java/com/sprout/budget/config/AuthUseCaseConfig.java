package com.sprout.budget.config;

import com.sprout.budget.application.port.AccessTokenIssuerPort;
import com.sprout.budget.application.port.DeploymentModePort;
import com.sprout.budget.application.port.PasswordHasherPort;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.application.usecase.auth.ExchangeAuthCodeUseCase;
import com.sprout.budget.application.usecase.auth.GetAuthConfigUseCase;
import com.sprout.budget.application.usecase.auth.GetMeUseCase;
import com.sprout.budget.application.usecase.auth.ListSessionsUseCase;
import com.sprout.budget.application.usecase.auth.LoginUseCase;
import com.sprout.budget.application.usecase.auth.LogoutAllUseCase;
import com.sprout.budget.application.usecase.auth.LogoutUseCase;
import com.sprout.budget.application.usecase.auth.RefreshSessionUseCase;
import com.sprout.budget.application.usecase.auth.RegisterUserUseCase;
import com.sprout.budget.application.usecase.auth.RequestPasswordResetUseCase;
import com.sprout.budget.application.usecase.auth.ResetPasswordUseCase;
import com.sprout.budget.application.usecase.auth.RevokeSessionUseCase;
import com.sprout.budget.domain.port.AuthExchangeCodeRepository;
import com.sprout.budget.domain.port.IdentityRepository;
import com.sprout.budget.domain.port.LoginAuditRepository;
import com.sprout.budget.domain.port.PasswordResetTokenRepository;
import com.sprout.budget.domain.port.RefreshTokenRepository;
import com.sprout.budget.domain.port.SetupTokenRepository;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.port.TenantRepository;
import com.sprout.budget.domain.port.UserRepository;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class AuthUseCaseConfig {

    @Bean
    GetAuthConfigUseCase getAuthConfigUseCase(
            AuthProperties authProperties,
            UserRepository userRepository,
            SetupTokenRepository setupTokenRepository,
            DeploymentModePort deploymentModePort
    ) {
        return new GetAuthConfigUseCase(
                authProperties.isEnforce(),
                authProperties.getAuth0().isEnabled(),
                authProperties.getAuth0().getDomain(),
                authProperties.getAuth0().getClientId(),
                userRepository,
                setupTokenRepository,
                deploymentModePort
        );
    }

    @Bean
    RegisterUserUseCase registerUserUseCase(
            UserRepository userRepository,
            IdentityRepository identityRepository,
            TenantRepository tenantRepository,
            TenantMembershipRepository tenantMembershipRepository,
            SetupTokenRepository setupTokenRepository,
            PasswordHasherPort passwordHasher,
            AccessTokenIssuerPort accessTokenIssuer,
            RefreshTokenServicePort refreshTokenService,
            LoginAuditRepository loginAuditRepository,
            DeploymentModePort deploymentModePort,
            AuthProperties authProperties
    ) {
        return new RegisterUserUseCase(
                userRepository,
                identityRepository,
                tenantRepository,
                tenantMembershipRepository,
                setupTokenRepository,
                passwordHasher,
                accessTokenIssuer,
                refreshTokenService,
                loginAuditRepository,
                deploymentModePort,
                authProperties.getJwt().getAccessTokenTtl(),
                authProperties.getJwt().getRefreshTokenTtl()
        );
    }

    @Bean
    LoginUseCase loginUseCase(
            UserRepository userRepository,
            IdentityRepository identityRepository,
            TenantMembershipRepository tenantMembershipRepository,
            PasswordHasherPort passwordHasher,
            AccessTokenIssuerPort accessTokenIssuer,
            RefreshTokenServicePort refreshTokenService,
            LoginAuditRepository loginAuditRepository,
            AuthProperties authProperties
    ) {
        return new LoginUseCase(
                userRepository,
                identityRepository,
                tenantMembershipRepository,
                passwordHasher,
                accessTokenIssuer,
                refreshTokenService,
                loginAuditRepository,
                authProperties.getJwt().getAccessTokenTtl(),
                authProperties.getJwt().getRefreshTokenTtl()
        );
    }

    @Bean
    RefreshSessionUseCase refreshSessionUseCase(
            RefreshTokenServicePort refreshTokenService,
            AuthProperties authProperties
    ) {
        return new RefreshSessionUseCase(refreshTokenService, authProperties.getJwt().getAccessTokenTtl());
    }

    @Bean
    LogoutUseCase logoutUseCase(UserContextPort userContext, RefreshTokenServicePort refreshTokenService) {
        return new LogoutUseCase(userContext, refreshTokenService);
    }

    @Bean
    LogoutAllUseCase logoutAllUseCase(
            UserContextPort userContext,
            UserRepository userRepository,
            RefreshTokenServicePort refreshTokenService
    ) {
        return new LogoutAllUseCase(userContext, userRepository, refreshTokenService);
    }

    @Bean
    GetMeUseCase getMeUseCase(
            UserContextPort userContext,
            UserRepository userRepository,
            TenantMembershipRepository tenantMembershipRepository
    ) {
        return new GetMeUseCase(userContext, userRepository, tenantMembershipRepository);
    }

    @Bean
    RequestPasswordResetUseCase requestPasswordResetUseCase(
            UserRepository userRepository,
            PasswordResetTokenRepository passwordResetTokenRepository,
            AuthProperties authProperties
    ) {
        return new RequestPasswordResetUseCase(
                userRepository,
                passwordResetTokenRepository,
                authProperties.getJwt().getResetTokenTtl()
        );
    }

    @Bean
    ResetPasswordUseCase resetPasswordUseCase(
            PasswordResetTokenRepository passwordResetTokenRepository,
            UserRepository userRepository,
            IdentityRepository identityRepository,
            PasswordHasherPort passwordHasher,
            RefreshTokenServicePort refreshTokenService
    ) {
        return new ResetPasswordUseCase(
                passwordResetTokenRepository,
                userRepository,
                identityRepository,
                passwordHasher,
                refreshTokenService
        );
    }

    @Bean
    ListSessionsUseCase listSessionsUseCase(UserContextPort userContext, RefreshTokenRepository refreshTokenRepository) {
        return new ListSessionsUseCase(userContext, refreshTokenRepository);
    }

    @Bean
    RevokeSessionUseCase revokeSessionUseCase(UserContextPort userContext, RefreshTokenRepository refreshTokenRepository) {
        return new RevokeSessionUseCase(userContext, refreshTokenRepository);
    }

    @Bean
    ExchangeAuthCodeUseCase exchangeAuthCodeUseCase(
            AuthExchangeCodeRepository authExchangeCodeRepository,
            UserRepository userRepository,
            TenantMembershipRepository tenantMembershipRepository,
            AccessTokenIssuerPort accessTokenIssuer,
            RefreshTokenServicePort refreshTokenService,
            AuthProperties authProperties
    ) {
        return new ExchangeAuthCodeUseCase(
                authExchangeCodeRepository,
                userRepository,
                tenantMembershipRepository,
                accessTokenIssuer,
                refreshTokenService,
                authProperties.getJwt().getAccessTokenTtl(),
                authProperties.getJwt().getRefreshTokenTtl()
        );
    }
}
