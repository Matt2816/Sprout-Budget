package com.sprout.budget.config;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "sprout.auth")
public class AuthProperties {

    private boolean enforce = true;
    private boolean allowDbKeys = false;
    private final Jwt jwt = new Jwt();
    private final Auth0 auth0 = new Auth0();

    public boolean isEnforce() {
        return enforce;
    }

    public void setEnforce(boolean enforce) {
        this.enforce = enforce;
    }

    public boolean isAllowDbKeys() {
        return allowDbKeys;
    }

    public void setAllowDbKeys(boolean allowDbKeys) {
        this.allowDbKeys = allowDbKeys;
    }

    public Jwt getJwt() {
        return jwt;
    }

    public Auth0 getAuth0() {
        return auth0;
    }

    public static class Jwt {
        private String issuer = "https://sprout.budget";
        private Duration accessTokenTtl = Duration.ofMinutes(15);
        private Duration refreshTokenTtl = Duration.ofDays(30);
        private Duration resetTokenTtl = Duration.ofHours(1);
        private String signingKey = "";

        public String getIssuer() {
            return issuer;
        }

        public void setIssuer(String issuer) {
            this.issuer = issuer;
        }

        public Duration getAccessTokenTtl() {
            return accessTokenTtl;
        }

        public void setAccessTokenTtl(Duration accessTokenTtl) {
            this.accessTokenTtl = accessTokenTtl;
        }

        public Duration getRefreshTokenTtl() {
            return refreshTokenTtl;
        }

        public void setRefreshTokenTtl(Duration refreshTokenTtl) {
            this.refreshTokenTtl = refreshTokenTtl;
        }

        public Duration getResetTokenTtl() {
            return resetTokenTtl;
        }

        public void setResetTokenTtl(Duration resetTokenTtl) {
            this.resetTokenTtl = resetTokenTtl;
        }

        public String getSigningKey() {
            return signingKey;
        }

        public void setSigningKey(String signingKey) {
            this.signingKey = signingKey;
        }
    }

    public static class Auth0 {
        private boolean enabled = false;
        private String domain = "";
        private String clientId = "";
        private String clientSecret = "";
        private String audience = "";
        private String redirectUri = "";
        private String mobileDeepLink = "https://app.sprout.budget/auth/callback";

        public boolean isEnabled() {
            return enabled;
        }

        public void setEnabled(boolean enabled) {
            this.enabled = enabled;
        }

        public String getDomain() {
            return domain;
        }

        public void setDomain(String domain) {
            this.domain = domain;
        }

        public String getClientId() {
            return clientId;
        }

        public void setClientId(String clientId) {
            this.clientId = clientId;
        }

        public String getClientSecret() {
            return clientSecret;
        }

        public void setClientSecret(String clientSecret) {
            this.clientSecret = clientSecret;
        }

        public String getAudience() {
            return audience;
        }

        public void setAudience(String audience) {
            this.audience = audience;
        }

        public String getRedirectUri() {
            return redirectUri;
        }

        public void setRedirectUri(String redirectUri) {
            this.redirectUri = redirectUri;
        }

        public String getMobileDeepLink() {
            return mobileDeepLink;
        }

        public void setMobileDeepLink(String mobileDeepLink) {
            this.mobileDeepLink = mobileDeepLink;
        }
    }
}
