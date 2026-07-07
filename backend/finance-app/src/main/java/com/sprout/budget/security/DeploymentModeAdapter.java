package com.sprout.budget.security;

import com.sprout.budget.application.port.DeploymentModePort;
import com.sprout.budget.config.DeploymentProperties;
import org.springframework.stereotype.Component;

@Component
public class DeploymentModeAdapter implements DeploymentModePort {

    private final DeploymentProperties deploymentProperties;

    public DeploymentModeAdapter(DeploymentProperties deploymentProperties) {
        this.deploymentProperties = deploymentProperties;
    }

    @Override
    public boolean isCloud() {
        return deploymentProperties.isCloud();
    }

    @Override
    public boolean isSelfHost() {
        return deploymentProperties.isSelfHost();
    }

    @Override
    public String deploymentMode() {
        return deploymentProperties.getMode();
    }
}
