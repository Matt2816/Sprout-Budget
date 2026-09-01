package com.sprout.budget.security;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.when;

import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.port.UserRepository;
import java.time.Instant;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;

@ExtendWith(MockitoExtension.class)
class SproutJwtValidatorTest {

    @Mock
    private UserRepository userRepository;

    @InjectMocks
    private SproutJwtValidator validator;

    @Test
    void rejectsPendingVerificationUsers() {
        UserId userId = UserId.generate();
        User pending = new User(
                userId,
                "pending@example.com",
                "Pending",
                false,
                UserStatus.PENDING_VERIFICATION,
                Instant.EPOCH,
                Instant.EPOCH,
                Instant.EPOCH
        );
        when(userRepository.findById(userId)).thenReturn(Optional.of(pending));

        Jwt token = Jwt.withTokenValue("token")
                .header("alg", "RS256")
                .subject(userId.value().toString())
                .issuedAt(Instant.now())
                .build();

        OAuth2TokenValidatorResult result = validator.validate(token);
        assertTrue(result.hasErrors());
    }

    @Test
    void acceptsActiveUsers() {
        UserId userId = UserId.generate();
        User active = new User(
                userId,
                "active@example.com",
                "Active",
                true,
                UserStatus.ACTIVE,
                Instant.EPOCH,
                Instant.EPOCH,
                Instant.EPOCH
        );
        when(userRepository.findById(userId)).thenReturn(Optional.of(active));

        Jwt token = Jwt.withTokenValue("token")
                .header("alg", "RS256")
                .subject(userId.value().toString())
                .issuedAt(Instant.now())
                .build();

        OAuth2TokenValidatorResult result = validator.validate(token);
        assertFalse(result.hasErrors());
    }
}
