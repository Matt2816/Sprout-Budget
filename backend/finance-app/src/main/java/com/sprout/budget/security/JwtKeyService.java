package com.sprout.budget.security;

import com.sprout.budget.config.AuthProperties;
import com.sprout.budget.domain.port.AuthSecretRepository;
import jakarta.annotation.PostConstruct;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.interfaces.RSAPrivateKey;
import java.security.interfaces.RSAPublicKey;
import java.util.Base64;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

@Service
public class JwtKeyService {

    private static final Logger log = LoggerFactory.getLogger(JwtKeyService.class);
    private static final String SECRET_ID = "jwt-rsa-keypair";

    private final AuthProperties authProperties;
    private final AuthSecretRepository authSecretRepository;
    private RSAPrivateKey privateKey;
    private RSAPublicKey publicKey;

    public JwtKeyService(AuthProperties authProperties, AuthSecretRepository authSecretRepository) {
        this.authProperties = authProperties;
        this.authSecretRepository = authSecretRepository;
    }

    @PostConstruct
    void init() {
        if (authProperties.getJwt().getSigningKey() != null
                && !authProperties.getJwt().getSigningKey().isBlank()) {
            loadFromConfig(authProperties.getJwt().getSigningKey());
            return;
        }
        if (!authProperties.isAllowDbKeys()) {
            throw new IllegalStateException(
                    "JWT signing key not configured. Set SPROUT_JWT_SIGNING_KEY or "
                            + "SPROUT_AUTH_ALLOW_DB_KEYS=true to permit DB-generated keys (not recommended for production)"
            );
        }
        log.warn(
                "SPROUT_AUTH_ALLOW_DB_KEYS=true: JWT keys will be loaded from or persisted to auth_secrets. "
                        + "Prefer SPROUT_JWT_SIGNING_KEY (PEM or base64 private:public) for production."
        );
        authSecretRepository.findById(SECRET_ID).ifPresentOrElse(this::loadFromStored, this::generateAndPersist);
    }

    public RSAPrivateKey privateKey() {
        return privateKey;
    }

    public RSAPublicKey publicKey() {
        return publicKey;
    }

    private void generateAndPersist() {
        try {
            KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
            generator.initialize(2048);
            KeyPair keyPair = generator.generateKeyPair();
            privateKey = (RSAPrivateKey) keyPair.getPrivate();
            publicKey = (RSAPublicKey) keyPair.getPublic();
            authSecretRepository.save(SECRET_ID, encodeKeyPair());
            log.info("Generated new JWT RSA key pair and persisted to auth_secrets");
        } catch (Exception e) {
            throw new IllegalStateException("Failed to generate JWT key pair", e);
        }
    }

    private void loadFromStored(String value) {
        decodeKeyPair(value);
        log.info("Loaded JWT RSA key pair from auth_secrets");
    }

    private void loadFromConfig(String pemBundle) {
        decodeKeyPair(pemBundle);
        log.info("Loaded JWT RSA key pair from configuration");
    }

    private String encodeKeyPair() {
        return Base64.getEncoder().encodeToString(privateKey.getEncoded())
                + ":"
                + Base64.getEncoder().encodeToString(publicKey.getEncoded());
    }

    private void decodeKeyPair(String value) {
        String[] parts = value.split(":", 2);
        if (parts.length != 2) {
            throw new IllegalStateException("Invalid JWT key pair format");
        }
        try {
            var keyFactory = java.security.KeyFactory.getInstance("RSA");
            privateKey = (RSAPrivateKey) keyFactory.generatePrivate(
                    new java.security.spec.PKCS8EncodedKeySpec(Base64.getDecoder().decode(parts[0]))
            );
            publicKey = (RSAPublicKey) keyFactory.generatePublic(
                    new java.security.spec.X509EncodedKeySpec(Base64.getDecoder().decode(parts[1]))
            );
        } catch (Exception e) {
            throw new IllegalStateException("Failed to decode JWT key pair", e);
        }
    }
}
