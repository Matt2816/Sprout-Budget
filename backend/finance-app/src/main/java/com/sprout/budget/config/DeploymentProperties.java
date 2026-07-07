package com.sprout.budget.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "sprout.deployment")
public class DeploymentProperties {

    private String mode = "selfhost";

    public String getMode() {
        return mode;
    }

    public void setMode(String mode) {
        this.mode = mode;
    }

    public boolean isCloud() {
        return "cloud".equalsIgnoreCase(mode);
    }

    public boolean isSelfHost() {
        return !isCloud();
    }
}
