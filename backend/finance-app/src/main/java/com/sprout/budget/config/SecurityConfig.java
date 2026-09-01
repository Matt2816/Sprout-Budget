package com.sprout.budget.config;

import com.sprout.budget.security.JwtKeyService;
import com.sprout.budget.security.SproutJwtGrantedAuthoritiesConverter;
import com.sprout.budget.security.SproutJwtValidator;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;
import org.springframework.security.oauth2.server.resource.web.DefaultBearerTokenResolver;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.CorsConfigurationSource;

@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {

    private final AuthProperties authProperties;
    private final JwtKeyService jwtKeyService;
    private final SproutJwtValidator sproutJwtValidator;
    private final CorsConfigurationSource corsConfigurationSource;

    public SecurityConfig(
            AuthProperties authProperties,
            JwtKeyService jwtKeyService,
            SproutJwtValidator sproutJwtValidator,
            CorsConfigurationSource corsConfigurationSource
    ) {
        this.authProperties = authProperties;
        this.jwtKeyService = jwtKeyService;
        this.sproutJwtValidator = sproutJwtValidator;
        this.corsConfigurationSource = corsConfigurationSource;
    }

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http.cors(cors -> cors.configurationSource(corsConfigurationSource))
                .csrf(csrf -> csrf.disable())
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> {
                    auth.requestMatchers(HttpMethod.OPTIONS, "/**").permitAll();
                    auth.requestMatchers(
                            "/api/v1/auth/config",
                            "/api/v1/auth/register",
                            "/api/v1/auth/login",
                            "/api/v1/auth/refresh",
                            "/api/v1/auth/logout",
                            "/api/v1/auth/password/forgot",
                            "/api/v1/auth/password/reset",
                            "/api/v1/auth/auth0/**",
                            "/api/v1/auth/exchange",
                            "/actuator/health",
                            "/actuator/health/**"
                    ).permitAll();
                    if (authProperties.isEnforce()) {
                        auth.requestMatchers(
                                "/api/v1/auth/me",
                                "/api/v1/auth/logout-all",
                                "/api/v1/auth/sessions",
                                "/api/v1/auth/sessions/**"
                        ).authenticated();
                        auth.requestMatchers("/actuator/prometheus", "/swagger-ui/**", "/api/v1/openapi/**")
                                .authenticated();
                        auth.anyRequest().authenticated();
                    } else {
                        auth.requestMatchers("/actuator/prometheus", "/actuator/info").denyAll();
                        auth.anyRequest().permitAll();
                    }
                })
                .oauth2ResourceServer(oauth2 -> oauth2
                        .bearerTokenResolver(bearerTokenResolver())
                        .jwt(jwt -> jwt
                                .decoder(jwtDecoder())
                                .jwtAuthenticationConverter(jwtAuthenticationConverter())
                        )
                );
        return http.build();
    }

    /**
     * OPTIONS preflight must not require a Bearer token — browsers never send one on preflight.
     */
    @Bean
    BearerTokenResolver bearerTokenResolver() {
        DefaultBearerTokenResolver delegate = new DefaultBearerTokenResolver();
        return request -> {
            if (HttpMethod.OPTIONS.matches(request.getMethod())) {
                return null;
            }
            return delegate.resolve(request);
        };
    }

    @Bean
    JwtDecoder jwtDecoder() {
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withPublicKey(jwtKeyService.publicKey()).build();
        decoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(
                JwtValidators.createDefaultWithIssuer(authProperties.getJwt().getIssuer()),
                sproutJwtValidator
        ));
        return decoder;
    }

    @Bean
    JwtAuthenticationConverter jwtAuthenticationConverter() {
        JwtAuthenticationConverter converter = new JwtAuthenticationConverter();
        converter.setJwtGrantedAuthoritiesConverter(new SproutJwtGrantedAuthoritiesConverter());
        return converter;
    }
}
