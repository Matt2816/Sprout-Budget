package com.sprout.budget.application.port;

import java.util.List;

public interface DeploymentModePort {

    boolean isCloud();

    boolean isSelfHost();

    String deploymentMode();
}
