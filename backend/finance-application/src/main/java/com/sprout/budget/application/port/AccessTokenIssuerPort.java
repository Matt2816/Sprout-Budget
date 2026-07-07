package com.sprout.budget.application.port;

import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.tenant.TenantId;
import java.util.Set;

public interface AccessTokenIssuerPort {

    String issue(User user, TenantId tenantId, RoleName role, Set<String> permissions);
}
