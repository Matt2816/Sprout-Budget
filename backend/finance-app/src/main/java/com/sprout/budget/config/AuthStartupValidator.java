package com.sprout.budget.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.core.env.Environment;
import org.springframework.stereotype.Component;

/**
 * Refuses insecure auth configuration in production-like profiles.
 */
@Component
public class AuthStartupValidator {

    private static final Logger log = LoggerFactory.getLogger(AuthStartupValidator.class);

    private final AuthProperties authProperties;
    private final Environment environment;

    public AuthStartupValidator(AuthProperties authProperties, Environment environment) {
        this.authProperties = authProperties;
        this.environment = environment;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void validateAuthConfiguration() {
        if (!authProperties.isEnforce()) {
            String[] profiles = environment.getActiveProfiles();
            boolean prodOrCloud = hasProfile(profiles, "prod", "cloud");
            boolean devOrLocal = profiles.length == 0
                    || hasProfile(profiles, "dev", "local");

            if (prodOrCloud || !devOrLocal) {
                throw new IllegalStateException(
                        "SPROUT_AUTH_ENFORCE=false is only permitted under dev/local profiles, "
                                + "never in prod or cloud"
                );
            }

            log.warn("""
                    
                    ******************************************************************
                    * AUTH ENFORCEMENT IS DISABLED (SPROUT_AUTH_ENFORCE=false)       *
                    * Finance APIs are open; BOOTSTRAP tenant fallback is active.    *
                    * For local development only — never use in production.            *
                    ******************************************************************
                    """);
        }
    }

    private static boolean hasProfile(String[] profiles, String... names) {
        for (String profile : profiles) {
            for (String name : names) {
                if (profile.equalsIgnoreCase(name)) {
                    return true;
                }
            }
        }
        return false;
    }
}
