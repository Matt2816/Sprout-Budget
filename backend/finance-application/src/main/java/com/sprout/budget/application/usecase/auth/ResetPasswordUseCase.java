package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.PasswordHasherPort;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.domain.auth.Identity;
import com.sprout.budget.domain.port.IdentityRepository;
import com.sprout.budget.domain.port.PasswordResetTokenRepository;
import com.sprout.budget.domain.port.UserRepository;
import java.time.Instant;

public class ResetPasswordUseCase {

    private final PasswordResetTokenRepository passwordResetTokenRepository;
    private final UserRepository userRepository;
    private final IdentityRepository identityRepository;
    private final PasswordHasherPort passwordHasher;
    private final RefreshTokenServicePort refreshTokenService;

    public ResetPasswordUseCase(
            PasswordResetTokenRepository passwordResetTokenRepository,
            UserRepository userRepository,
            IdentityRepository identityRepository,
            PasswordHasherPort passwordHasher,
            RefreshTokenServicePort refreshTokenService
    ) {
        this.passwordResetTokenRepository = passwordResetTokenRepository;
        this.userRepository = userRepository;
        this.identityRepository = identityRepository;
        this.passwordHasher = passwordHasher;
        this.refreshTokenService = refreshTokenService;
    }

    public void execute(String rawToken, String newPassword) {
        if (newPassword == null || newPassword.length() < 10) {
            throw new AuthException("Invalid reset request");
        }
        var userId = passwordResetTokenRepository.consumeIfValid(rawToken)
                .orElseThrow(() -> new AuthException("Invalid reset request"));

        var user = userRepository.findById(userId)
                .orElseThrow(() -> new AuthException("Invalid reset request"));
        userRepository.save(user.withPasswordChanged());
        refreshTokenService.revokeAll(userId, Instant.now());

        Identity identity = identityRepository.findLocalByUserId(userId)
                .orElseThrow(() -> new AuthException("Invalid reset request"));
        identityRepository.save(new Identity(
                identity.id(),
                identity.userId(),
                identity.provider(),
                identity.providerSubject(),
                passwordHasher.hash(newPassword),
                identity.createdAt()
        ));
    }
}
