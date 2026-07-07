package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.port.DeploymentModePort;
import com.sprout.budget.application.result.AuthConfigResult;
import com.sprout.budget.domain.port.SetupTokenRepository;
import com.sprout.budget.domain.port.UserRepository;
import java.util.List;

public class GetAuthConfigUseCase {

    private static final int MIN_PASSWORD_LENGTH = 10;

    private final boolean enforce;
    private final boolean auth0Enabled;
    private final String auth0Domain;
    private final String auth0ClientId;
    private final UserRepository userRepository;
    private final SetupTokenRepository setupTokenRepository;
    private final DeploymentModePort deploymentModePort;

    public GetAuthConfigUseCase(
            boolean enforce,
            boolean auth0Enabled,
            String auth0Domain,
            String auth0ClientId,
            UserRepository userRepository,
            SetupTokenRepository setupTokenRepository,
            DeploymentModePort deploymentModePort
    ) {
        this.enforce = enforce;
        this.auth0Enabled = auth0Enabled;
        this.auth0Domain = auth0Domain;
        this.auth0ClientId = auth0ClientId;
        this.userRepository = userRepository;
        this.setupTokenRepository = setupTokenRepository;
        this.deploymentModePort = deploymentModePort;
    }

    public AuthConfigResult execute() {
        boolean setupRequired = deploymentModePort.isSelfHost()
                && !userRepository.existsAny()
                && setupTokenRepository.hasUnusedToken();
        var providers = new java.util.ArrayList<String>();
        providers.add("local");
        if (auth0Enabled) {
            providers.add("auth0");
        }
        return new AuthConfigResult(
                enforce,
                setupRequired,
                List.copyOf(providers),
                auth0Enabled,
                auth0Enabled ? auth0Domain : null,
                auth0Enabled ? auth0ClientId : null,
                MIN_PASSWORD_LENGTH,
                deploymentModePort.deploymentMode()
        );
    }
}
