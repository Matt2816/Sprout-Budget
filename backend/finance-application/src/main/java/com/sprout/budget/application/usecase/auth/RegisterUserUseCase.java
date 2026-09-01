package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.command.RegisterUserCommand;
import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.AccessTokenIssuerPort;
import com.sprout.budget.application.port.DeploymentModePort;
import com.sprout.budget.application.port.PasswordHasherPort;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.application.result.AuthTokenPair;
import com.sprout.budget.domain.auth.Identity;
import com.sprout.budget.domain.auth.IdentityId;
import com.sprout.budget.domain.auth.IdentityProvider;
import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.port.IdentityRepository;
import com.sprout.budget.domain.port.LoginAuditRepository;
import com.sprout.budget.domain.port.SetupTokenRepository;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.port.TenantRepository;
import com.sprout.budget.domain.port.UserRepository;
import com.sprout.budget.domain.tenant.TenantId;
import java.time.Instant;
import java.util.Locale;
import java.util.regex.Pattern;

public class RegisterUserUseCase {

    private static final int MIN_PASSWORD_LENGTH = 10;
    private static final Pattern EMAIL_PATTERN = Pattern.compile("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$");

    private final UserRepository userRepository;
    private final IdentityRepository identityRepository;
    private final TenantRepository tenantRepository;
    private final TenantMembershipRepository tenantMembershipRepository;
    private final SetupTokenRepository setupTokenRepository;
    private final PasswordHasherPort passwordHasher;
    private final AccessTokenIssuerPort accessTokenIssuer;
    private final RefreshTokenServicePort refreshTokenService;
    private final LoginAuditRepository loginAuditRepository;
    private final DeploymentModePort deploymentModePort;
    private final java.time.Duration accessTokenTtl;
    private final java.time.Duration refreshTokenTtl;

    public RegisterUserUseCase(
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
            java.time.Duration accessTokenTtl,
            java.time.Duration refreshTokenTtl
    ) {
        this.userRepository = userRepository;
        this.identityRepository = identityRepository;
        this.tenantRepository = tenantRepository;
        this.tenantMembershipRepository = tenantMembershipRepository;
        this.setupTokenRepository = setupTokenRepository;
        this.passwordHasher = passwordHasher;
        this.accessTokenIssuer = accessTokenIssuer;
        this.refreshTokenService = refreshTokenService;
        this.loginAuditRepository = loginAuditRepository;
        this.deploymentModePort = deploymentModePort;
        this.accessTokenTtl = accessTokenTtl;
        this.refreshTokenTtl = refreshTokenTtl;
    }

    public AuthTokenPair execute(RegisterUserCommand command) {
        String email = normalizeEmail(command.email());
        validateRegistration(email, command.password(), command.setupToken());

        boolean firstUser = !userRepository.existsAny();
        if (firstUser && deploymentModePort.isSelfHost()) {
            if (!setupTokenRepository.consumeIfValid(command.setupToken().trim())) {
                throw new AuthException("Setup token required for first account");
            }
        }

        RoleName role = resolveRole(firstUser);
        TenantId tenantId = resolveTenant(firstUser, email);
        String passwordHash = passwordHasher.hash(command.password());

        Instant now = Instant.now();
        UserId userId = UserId.generate();
        boolean emailVerified = deploymentModePort.isSelfHost();

        User user = new User(
                userId,
                email,
                resolveDisplayName(command.displayName(), email),
                emailVerified,
                deploymentModePort.isCloud() ? UserStatus.PENDING_VERIFICATION : UserStatus.ACTIVE,
                now,
                now,
                now
        );
        userRepository.save(user);

        Identity identity = new Identity(
                IdentityId.generate(),
                userId,
                IdentityProvider.LOCAL,
                null,
                passwordHash,
                now
        );
        identityRepository.save(identity);

        tenantMembershipRepository.save(new TenantMembership(userId, tenantId, role, now));

        loginAuditRepository.record(userId, email, "REGISTER", command.ipAddress(), command.userAgent(), true);

        if (user.status() != UserStatus.ACTIVE) {
            // Account persisted; do not issue finance tokens until verified.
            return null;
        }

        return AuthTokenSupport.issueForUser(
                user,
                tenantId,
                role,
                tenantMembershipRepository,
                accessTokenIssuer,
                refreshTokenService,
                command.deviceInfo(),
                now,
                accessTokenTtl,
                refreshTokenTtl
        );
    }

    private void validateRegistration(String email, String password, String setupToken) {
        if (!EMAIL_PATTERN.matcher(email).matches()) {
            throw new AuthException("Invalid email or password");
        }
        if (password == null || password.length() < MIN_PASSWORD_LENGTH) {
            throw new AuthException("Invalid email or password");
        }
        if (userRepository.findByEmail(email).isPresent()) {
            throw new AuthException("If this email can be used, check your inbox for next steps");
        }
        if (!userRepository.existsAny() && deploymentModePort.isSelfHost()) {
            if (setupToken == null || setupToken.isBlank()
                    || !setupTokenRepository.isValidUnusedToken(setupToken.trim())) {
                throw new AuthException("Setup token required for first account");
            }
        }
    }

    private RoleName resolveRole(boolean firstUser) {
        if (firstUser && deploymentModePort.isSelfHost()) {
            return RoleName.ADMIN;
        }
        return RoleName.USER;
    }

    private TenantId resolveTenant(boolean firstUser, String email) {
        if (firstUser && deploymentModePort.isSelfHost()) {
            return TenantId.BOOTSTRAP;
        }
        String tenantName = deploymentModePort.isCloud()
                ? email.split("@")[0] + "'s Household"
                : "Household";
        String mode = deploymentModePort.isCloud() ? "CLOUD" : "SELFHOST";
        return tenantRepository.create(tenantName, mode);
    }

    private static String normalizeEmail(String email) {
        return email == null ? "" : email.trim().toLowerCase(Locale.ROOT);
    }

    private static String resolveDisplayName(String displayName, String email) {
        if (displayName != null && !displayName.isBlank()) {
            return displayName.trim();
        }
        return email.split("@")[0];
    }
}
