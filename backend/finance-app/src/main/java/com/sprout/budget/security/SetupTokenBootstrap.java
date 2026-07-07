package com.sprout.budget.security;

import com.sprout.budget.config.AuthProperties;
import com.sprout.budget.domain.port.SetupTokenRepository;
import com.sprout.budget.domain.port.UserRepository;
import jakarta.annotation.PostConstruct;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

@Component
public class SetupTokenBootstrap {

    private static final Logger log = LoggerFactory.getLogger(SetupTokenBootstrap.class);
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    private final UserRepository userRepository;
    private final SetupTokenRepository setupTokenRepository;
    private final AuthProperties authProperties;

    public SetupTokenBootstrap(
            UserRepository userRepository,
            SetupTokenRepository setupTokenRepository,
            AuthProperties authProperties
    ) {
        this.userRepository = userRepository;
        this.setupTokenRepository = setupTokenRepository;
        this.authProperties = authProperties;
    }

    @PostConstruct
    void bootstrap() {
        if (userRepository.existsAny()) {
            return;
        }
        if (setupTokenRepository.hasUnusedToken()) {
            if (!userRepository.existsAny()) {
                log.warn("""
                        
                        ============================================================
                        SPROUT SETUP PENDING — a setup token was already issued.
                        The raw token is only printed once (first boot) and is not stored.
                        Search logs from the first API startup for "SPROUT SETUP TOKEN".
                        To issue a new token: DELETE FROM setup_tokens; then restart the API.
                        ============================================================
                        """);
            }
            return;
        }
        String rawToken = generateToken();
        setupTokenRepository.saveTokenHash(
                sha256(rawToken),
                Instant.now().plus(java.time.Duration.ofDays(7))
        );
        log.warn("""
                
                ============================================================
                SPROUT SETUP TOKEN (required for first admin registration)
                Token: {}
                Enter this token in the app when creating the first account.
                This token is single-use and expires in 7 days.
                ============================================================
                """, rawToken);
    }

    private static String generateToken() {
        byte[] bytes = new byte[24];
        SECURE_RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    private static String sha256(String value) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
