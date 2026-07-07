package com.sprout.budget.security;

import com.sprout.budget.application.port.AccessTokenIssuerPort;
import com.sprout.budget.config.AuthProperties;
import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.tenant.TenantId;
import com.nimbusds.jose.JOSEObjectType;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.time.Instant;
import java.util.Date;
import java.util.Set;
import java.util.UUID;
import org.springframework.stereotype.Component;

@Component
public class RsaJwtAccessTokenIssuer implements AccessTokenIssuerPort {

    private final JwtKeyService jwtKeyService;
    private final AuthProperties authProperties;

    public RsaJwtAccessTokenIssuer(JwtKeyService jwtKeyService, AuthProperties authProperties) {
        this.jwtKeyService = jwtKeyService;
        this.authProperties = authProperties;
    }

    @Override
    public String issue(User user, TenantId tenantId, RoleName role, Set<String> permissions) {
        Instant now = Instant.now();
        Instant expiresAt = now.plus(authProperties.getJwt().getAccessTokenTtl());

        JWTClaimsSet claims = new JWTClaimsSet.Builder()
                .subject(user.id().value().toString())
                .issuer(authProperties.getJwt().getIssuer())
                .issueTime(Date.from(now))
                .expirationTime(Date.from(expiresAt))
                .jwtID(UUID.randomUUID().toString())
                .claim("tenant_id", tenantId.value().toString())
                .claim("email", user.email())
                .claim("role", role.name())
                .claim("permissions", permissions.stream().sorted().toList())
                .build();

        try {
            SignedJWT signedJwt = new SignedJWT(
                    new JWSHeader.Builder(JWSAlgorithm.RS256).type(JOSEObjectType.JWT).build(),
                    claims
            );
            signedJwt.sign(new RSASSASigner(jwtKeyService.privateKey()));
            return signedJwt.serialize();
        } catch (Exception e) {
            throw new IllegalStateException("Failed to issue access token", e);
        }
    }
}
