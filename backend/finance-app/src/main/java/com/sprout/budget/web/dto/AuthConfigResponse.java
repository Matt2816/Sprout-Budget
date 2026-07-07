package com.sprout.budget.web.dto;

import java.util.List;

public record AuthConfigResponse(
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
