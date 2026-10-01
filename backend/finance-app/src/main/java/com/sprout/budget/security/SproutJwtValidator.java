package com.sprout.budget.security;

import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.port.UserRepository;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Component;

@Component
public class SproutJwtValidator implements OAuth2TokenValidator<Jwt> {

    private final UserRepository userRepository;

    public SproutJwtValidator(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    @Override
    public OAuth2TokenValidatorResult validate(Jwt token) {
        try {
            UserId userId = UserId.parse(token.getSubject());
            User user = userRepository.findById(userId).orElse(null);
            if (user == null) {
                return OAuth2TokenValidatorResult.failure(
                        new OAuth2Error("invalid_token", "User not found", null)
                );
            }
            Instant issuedAt = token.getIssuedAt();
            if (issuedAt != null && isRevokedByTokensValidAfter(issuedAt, user.tokensValidAfter())) {
                return OAuth2TokenValidatorResult.failure(
                        new OAuth2Error("invalid_token", "Token revoked", null)
                );
            }
            if (user.status() == UserStatus.DISABLED) {
                return OAuth2TokenValidatorResult.failure(
                        new OAuth2Error("invalid_token", "User disabled", null)
                );
            }
            if (user.status() != UserStatus.ACTIVE) {
                return OAuth2TokenValidatorResult.failure(
                        new OAuth2Error("invalid_token", "Account not verified", null)
                );
            }
            return OAuth2TokenValidatorResult.success();
        } catch (Exception ex) {
            return OAuth2TokenValidatorResult.failure(
                    new OAuth2Error("invalid_token", "Invalid token", null)
            );
        }
    }

    /**
     * JWT {@code iat} is encoded with second precision, while {@code tokens_valid_after}
     * keeps sub-second timestamps from the database. Compare at second boundaries so a
     * token issued during signup is not rejected as revoked.
     */
    static boolean isRevokedByTokensValidAfter(Instant issuedAt, Instant tokensValidAfter) {
        return issuedAt.truncatedTo(ChronoUnit.SECONDS)
                .isBefore(tokensValidAfter.truncatedTo(ChronoUnit.SECONDS));
    }
}
