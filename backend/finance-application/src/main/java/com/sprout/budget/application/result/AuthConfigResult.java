package com.sprout.budget.application.result;

import java.util.List;

public record AuthConfigResult(
        boolean enforce,
        boolean setupRequired,
        List<String> providers,
        boolean auth0Enabled,
        String auth0Domain,
        String auth0ClientId,
        int minPasswordLength,
        String deploymentMode
) {
}
