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
     * 172.16.0.0/12 only — not all 172.x (RFC5735 shared space).
     */
    private static List<String> selfHostLanOriginPatterns() {
        List<String> patterns = new ArrayList<>();
        patterns.add("http://192.168.*:*");
        patterns.add("https://192.168.*:*");
        patterns.add("http://10.*:*");
        patterns.add("https://10.*:*");
        for (int secondOctet = 16; secondOctet <= 31; secondOctet++) {
            patterns.add("http://172." + secondOctet + ".*:*");
            patterns.add("https://172." + secondOctet + ".*:*");
        }
        return List.copyOf(patterns);
    }

    @Bean
    CorsConfigurationSource corsConfigurationSource(
            CorsProperties corsProperties,
            DeploymentProperties deploymentProperties
    ) {
        var patterns = new LinkedHashSet<>(corsProperties.getAllowedOriginPatterns());
        if (deploymentProperties.isSelfHost()) {
            patterns.addAll(selfHostLanOriginPatterns());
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
