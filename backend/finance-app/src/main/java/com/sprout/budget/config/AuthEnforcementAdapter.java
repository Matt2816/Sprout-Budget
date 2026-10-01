package com.sprout.budget.config;

import com.sprout.budget.application.port.AuthEnforcementPort;
import org.springframework.stereotype.Component;

@Component
public class AuthEnforcementAdapter implements AuthEnforcementPort {

    private final AuthProperties authProperties;

    public AuthEnforcementAdapter(AuthProperties authProperties) {
        this.authProperties = authProperties;
    }

    @Override
    public boolean isEnforced() {
        return authProperties.isEnforce();
    }
}
