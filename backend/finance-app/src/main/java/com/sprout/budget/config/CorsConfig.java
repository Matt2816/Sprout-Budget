package com.sprout.budget.config;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

@Configuration
public class CorsConfig {

    /**
     * RFC1918 LAN origins for self-host dev (Flutter web on phone/tablet, same Wi‑Fi).
     * Native iOS/Android apps do not use CORS; these patterns are browser-only.
     */
    private static final List<String> SELFHOST_LAN_ORIGIN_PATTERNS = List.of(
            "http://192.168.*:*",
            "https://192.168.*:*",
            "http://10.*:*",
            "https://10.*:*",
            "http://172.*:*",
            "https://172.*:*"
    );

    @Bean
    CorsConfigurationSource corsConfigurationSource(
            CorsProperties corsProperties,
            DeploymentProperties deploymentProperties
    ) {
        var patterns = new LinkedHashSet<>(corsProperties.getAllowedOriginPatterns());
        if (deploymentProperties.isSelfHost()) {
            patterns.addAll(SELFHOST_LAN_ORIGIN_PATTERNS);
        }

        CorsConfiguration configuration = new CorsConfiguration();
        configuration.setAllowedOriginPatterns(new ArrayList<>(patterns));
        configuration.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        configuration.setAllowedHeaders(List.of(
                "Authorization",
                "Content-Type",
                "Accept",
                "Origin",
                "X-Requested-With",
                "X-Request-Id",
                "Idempotency-Key"
        ));
        configuration.setExposedHeaders(List.of("X-Request-Id"));
        configuration.setAllowCredentials(true);
        configuration.setMaxAge(3600L);

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", configuration);
        return source;
    }
}
