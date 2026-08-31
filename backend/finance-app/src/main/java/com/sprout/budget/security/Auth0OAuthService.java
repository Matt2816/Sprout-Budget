package com.sprout.budget.security;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.config.AuthProperties;
import com.sprout.budget.domain.auth.Identity;
import com.sprout.budget.domain.auth.IdentityId;
import com.sprout.budget.domain.auth.IdentityProvider;
import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.port.AuthExchangeCodeRepository;
import com.sprout.budget.domain.port.IdentityRepository;
import com.sprout.budget.domain.port.OAuthStateRepository;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.port.TenantRepository;
import com.sprout.budget.domain.port.UserRepository;
import com.sprout.budget.domain.tenant.TenantId;
import java.net.URI;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Map;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtDecoders;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.stereotype.Service;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import org.springframework.web.util.UriComponentsBuilder;

@Service
@ConditionalOnProperty(prefix = "sprout.auth.auth0", name = "enabled", havingValue = "true")
public class Auth0OAuthService {

    private static final Logger log = LoggerFactory.getLogger(Auth0OAuthService.class);
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    private final AuthProperties authProperties;
    private final OAuthStateRepository oauthStateRepository;
    private final AuthExchangeCodeRepository authExchangeCodeRepository;
    private final UserRepository userRepository;
    private final IdentityRepository identityRepository;
    private final TenantRepository tenantRepository;
    private final TenantMembershipRepository tenantMembershipRepository;

    public Auth0OAuthService(
            AuthProperties authProperties,
            OAuthStateRepository oauthStateRepository,
            AuthExchangeCodeRepository authExchangeCodeRepository,
            UserRepository userRepository,
            IdentityRepository identityRepository,
            TenantRepository tenantRepository,
            TenantMembershipRepository tenantMembershipRepository
    ) {
        this.authProperties = authProperties;
        this.oauthStateRepository = oauthStateRepository;
        this.authExchangeCodeRepository = authExchangeCodeRepository;
        this.userRepository = userRepository;
        this.identityRepository = identityRepository;
        this.tenantRepository = tenantRepository;
        this.tenantMembershipRepository = tenantMembershipRepository;
    }

    private final RestClient restClient = RestClient.create();
    private volatile JwtDecoder idTokenDecoder;

    public String buildAuthorizeUrl() {
        String state = randomUrlSafe(32);
        String codeVerifier = randomUrlSafe(64);
        String codeChallenge = sha256Base64Url(codeVerifier);
        oauthStateRepository.save(
                sha256Hex(state),
                codeVerifier,
                authProperties.getAuth0().getMobileDeepLink(),
                Instant.now().plus(java.time.Duration.ofMinutes(10))
        );

        return UriComponentsBuilder
                .fromUri(URI.create("https://" + authProperties.getAuth0().getDomain() + "/authorize"))
                .queryParam("response_type", "code")
                .queryParam("client_id", authProperties.getAuth0().getClientId())
                .queryParam("redirect_uri", authProperties.getAuth0().getRedirectUri())
                .queryParam("scope", "openid profile email")
                .queryParam("state", state)
                .queryParam("code_challenge", codeChallenge)
                .queryParam("code_challenge_method", "S256")
                .queryParam("audience", authProperties.getAuth0().getAudience())
                .build(true)
                .toUriString();
    }

    public String handleCallback(String code, String state) {
        var stateRecord = oauthStateRepository.consumeIfValid(state)
                .orElseThrow(() -> new AuthException("Invalid OAuth state"));

        Map<String, Object> tokenResponse = exchangeCode(code, stateRecord.codeVerifier());
        @SuppressWarnings("unchecked")
        Map<String, Object> idTokenClaims = parseIdTokenClaims((String) tokenResponse.get("id_token"));

        String subject = (String) idTokenClaims.get("sub");
        String email = (String) idTokenClaims.get("email");
        Boolean emailVerified = (Boolean) idTokenClaims.get("email_verified");
        if (subject == null || email == null) {
            throw new AuthException("Auth0 identity incomplete");
        }

        UserId userId = resolveOrCreateUser(subject, email, Boolean.TRUE.equals(emailVerified));
        String exchangeCode = randomUrlSafe(32);
        authExchangeCodeRepository.save(userId, sha256Hex(exchangeCode), Instant.now().plus(java.time.Duration.ofMinutes(2)));

        String redirect = stateRecord.redirectTarget() != null
                ? stateRecord.redirectTarget()
                : authProperties.getAuth0().getMobileDeepLink();
        return redirect + "?code=" + urlEncode(exchangeCode);
    }

    private UserId resolveOrCreateUser(String subject, String email, boolean auth0EmailVerified) {
        Optional<Identity> existing = identityRepository.findByProviderAndSubject(IdentityProvider.AUTH0, subject);
        if (existing.isPresent()) {
            return existing.get().userId();
        }

        Optional<User> byEmail = userRepository.findByEmail(email.toLowerCase());
        if (byEmail.isPresent()) {
            User user = byEmail.get();
            if (!user.emailVerified() || !auth0EmailVerified) {
                throw new AuthException("This email is already in use");
            }
            identityRepository.save(new Identity(
                    IdentityId.generate(),
                    user.id(),
                    IdentityProvider.AUTH0,
                    subject,
                    null,
                    Instant.now()
            ));
            return user.id();
        }

        Instant now = Instant.now();
        UserId userId = UserId.generate();
        User user = new User(
                userId,
                email.toLowerCase(),
                email.split("@")[0],
                auth0EmailVerified,
                auth0EmailVerified ? UserStatus.ACTIVE : UserStatus.PENDING_VERIFICATION,
                now,
                now,
                now
        );
        userRepository.save(user);
        identityRepository.save(new Identity(
                IdentityId.generate(),
                userId,
                IdentityProvider.AUTH0,
                subject,
                null,
                now
        ));
        TenantId tenantId = tenantRepository.create(user.displayName() + "'s Household", "CLOUD");
        tenantMembershipRepository.save(new TenantMembership(userId, tenantId, RoleName.USER, now));
        return userId;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> exchangeCode(String code, String codeVerifier) {
        MultiValueMap<String, String> body = new LinkedMultiValueMap<>();
        body.add("grant_type", "authorization_code");
        body.add("client_id", authProperties.getAuth0().getClientId());
        body.add("client_secret", authProperties.getAuth0().getClientSecret());
        body.add("code", code);
        body.add("redirect_uri", authProperties.getAuth0().getRedirectUri());
        body.add("code_verifier", codeVerifier);

        ResponseEntity<Map> response = restClient.post()
                .uri("https://" + authProperties.getAuth0().getDomain() + "/oauth/token")
                .contentType(MediaType.APPLICATION_FORM_URLENCODED)
                .body(body)
                .retrieve()
                .toEntity(Map.class);

        if (!response.getStatusCode().is2xxSuccessful() || response.getBody() == null) {
            log.warn("Auth0 token exchange failed status={}", response.getStatusCode());
            throw new AuthException("Auth0 login failed");
        }
        return response.getBody();
    }

    private Map<String, Object> parseIdTokenClaims(String idToken) {
        if (idToken == null || idToken.isBlank()) {
            throw new AuthException("Missing id_token");
        }
        try {
            Jwt jwt = idTokenDecoder().decode(idToken);
            return jwt.getClaims();
        } catch (JwtException ex) {
            throw new AuthException("Invalid id_token");
        }
    }

    private JwtDecoder idTokenDecoder() {
        JwtDecoder decoder = idTokenDecoder;
        if (decoder == null) {
            synchronized (this) {
                decoder = idTokenDecoder;
                if (decoder == null) {
                    String issuer = "https://" + authProperties.getAuth0().getDomain() + "/";
                    decoder = JwtDecoders.fromIssuerLocation(issuer);
                    idTokenDecoder = decoder;
                }
            }
        }
        return decoder;
    }

    private static String randomUrlSafe(int bytes) {
        byte[] raw = new byte[bytes];
        SECURE_RANDOM.nextBytes(raw);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(raw);
    }

    private static String sha256Hex(String value) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    private static String sha256Base64Url(String value) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return Base64.getUrlEncoder().withoutPadding()
                    .encodeToString(digest.digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    private static String urlEncode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8);
    }
}
