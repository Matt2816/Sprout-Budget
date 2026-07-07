package com.sprout.budget.application.result;

import com.sprout.budget.domain.auth.RoleName;
import java.util.Set;

public record UserProfileResult(
        String id,
        String email,
        String displayName,
        boolean emailVerified,
        String tenantId,
        RoleName role,
        Set<String> permissions
) {
}
