package com.sprout.budget.application.port;

import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.tenant.TenantId;
import java.util.Optional;
import java.util.Set;

public interface UserContextPort {

    Optional<UserId> currentUserId();

    Optional<TenantId> currentTenantIdOpt();

    boolean isAuthenticated();

    boolean hasRole(RoleName role);

    Set<String> permissions();
}
