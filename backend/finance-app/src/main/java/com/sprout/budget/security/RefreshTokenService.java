package com.sprout.budget.security;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.AccessTokenIssuerPort;
import com.sprout.budget.application.port.RefreshTokenServicePort;
import com.sprout.budget.config.AuthProperties;
import com.sprout.budget.domain.auth.RefreshToken;
import com.sprout.budget.domain.auth.RefreshTokenId;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.port.RefreshTokenRepository;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.port.UserRepository;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class RefreshTokenService implements RefreshTokenServicePort {

    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    private final RefreshTokenRepository refreshTokenRepository;
    private final UserRepository userRepository;
    private final TenantMembershipRepository tenantMembershipRepository;
    private final AccessTokenIssuerPort accessTokenIssuer;
    private final AuthProperties authProperties;

    public RefreshTokenService(
            RefreshTokenRepository refreshTokenRepository,
            UserRepository userRepository,
            TenantMembershipRepository tenantMembershipRepository,
            AccessTokenIssuerPort accessTokenIssuer,
            AuthProperties authProperties
    ) {
        this.refreshTokenRepository = refreshTokenRepository;
        this.userRepository = userRepository;
        this.tenantMembershipRepository = tenantMembershipRepository;
        this.accessTokenIssuer = accessTokenIssuer;
        this.authProperties = authProperties;
    }

    @Override
    public IssuedRefreshToken issue(UserId userId, String deviceInfo, Instant now) {
        String raw = generateRawToken();
        UUID familyId = UUID.randomUUID();
        Instant expiresAt = now.plus(authProperties.getJwt().getRefreshTokenTtl());
        refreshTokenRepository.save(new RefreshToken(
                RefreshTokenId.generate(),
                userId,
                familyId,
                sha256(raw),
                deviceInfo,
                now,
                expiresAt,
                null
        ));
        return new IssuedRefreshToken(raw, expiresAt);
    }

    @Override
    @Transactional
    public Optional<RotationResult> rotate(String rawToken, String deviceInfo, Instant now) {
        String hash = sha256(rawToken);
        Optional<RefreshToken> existingOpt = refreshTokenRepository.findByTokenHashForUpdate(hash);
        if (existingOpt.isEmpty()) {
            return Optional.empty();
        }
        RefreshToken existing = existingOpt.get();
        if (existing.revokedAt() != null) {
            refreshTokenRepository.revokeFamily(existing.familyId());
            return Optional.empty();
        }
        if (!existing.isActive(now)) {
            return Optional.empty();
        }

        refreshTokenRepository.save(existing.revoke(now));

        String newRaw = generateRawToken();
        Instant expiresAt = now.plus(authProperties.getJwt().getRefreshTokenTtl());
        refreshTokenRepository.save(new RefreshToken(
                RefreshTokenId.generate(),
                existing.userId(),
                existing.familyId(),
                sha256(newRaw),
                deviceInfo,
                now,
                expiresAt,
                null
        ));

        User user = userRepository.findById(existing.userId())
                .orElseThrow(() -> new AuthException("Invalid refresh token"));
        if (user.status() != UserStatus.ACTIVE) {
            refreshTokenRepository.revokeFamily(existing.familyId());
            throw new AuthException("Account is not active");
        }
        TenantMembership membership = tenantMembershipRepository.findPrimaryForUser(user.id())
                .orElseThrow(() -> new AuthException("Invalid refresh token"));
        var permissions = tenantMembershipRepository.findPermissionsForRole(membership.role());
        String accessToken = accessTokenIssuer.issue(user, membership.tenantId(), membership.role(), permissions);

        return Optional.of(new RotationResult(accessToken, newRaw, expiresAt));
    }

    @Override
    @Transactional
    public void revoke(String rawToken, Instant now) {
        refreshTokenRepository.findByTokenHash(sha256(rawToken)).ifPresent(token -> {
            if (token.revokedAt() == null) {
                refreshTokenRepository.save(token.revoke(now));
            }
        });
    }

    @Override
    @Transactional
    public void revokeAll(UserId userId, Instant now) {
        refreshTokenRepository.revokeAllForUser(userId, now);
    }

    private static String generateRawToken() {
        byte[] bytes = new byte[32];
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
