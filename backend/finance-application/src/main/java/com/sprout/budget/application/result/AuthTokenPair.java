package com.sprout.budget.application.result;

import com.sprout.budget.domain.auth.RoleName;
import java.time.Instant;
import java.util.Set;

public record AuthTokenPair(
        String accessToken,
        String refreshToken,
        Instant accessExpiresAt,
        Instant refreshExpiresAt,
        String userId,
        String tenantId,
        String email,
        String displayName,
        RoleName role,
        Set<String> permissions
) {
}
