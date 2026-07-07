package com.sprout.budget.web.dto;

import java.time.Instant;
import java.util.Set;

public record AuthTokenResponse(
        String accessToken,
        String refreshToken,
        Instant accessExpiresAt,
        Instant refreshExpiresAt,
        String userId,
        String tenantId,
        String email,
        String displayName,
        String role,
        Set<String> permissions
) {
}
