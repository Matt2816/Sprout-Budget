package com.sprout.budget.application.usecase.auth;

import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.port.UserContextPort;
import com.sprout.budget.application.result.UserProfileResult;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.port.UserRepository;

public class GetMeUseCase {

    private final UserContextPort userContext;
    private final UserRepository userRepository;
    private final TenantMembershipRepository tenantMembershipRepository;

    public GetMeUseCase(
            UserContextPort userContext,
            UserRepository userRepository,
            TenantMembershipRepository tenantMembershipRepository
    ) {
        this.userContext = userContext;
        this.userRepository = userRepository;
        this.tenantMembershipRepository = tenantMembershipRepository;
    }

    public UserProfileResult execute() {
        var userId = userContext.currentUserId()
                .orElseThrow(() -> new AuthException("Not authenticated"));
        var tenantId = userContext.currentTenantIdOpt()
                .orElseThrow(() -> new AuthException("Not authenticated"));

        var user = userRepository.findById(userId)
                .orElseThrow(() -> new AuthException("Not authenticated"));

        TenantMembership membership = tenantMembershipRepository
                .findByUserAndTenant(userId, tenantId)
                .orElseThrow(() -> new AuthException("Not authenticated"));

        return new UserProfileResult(
                user.id().value().toString(),
                user.email(),
                user.displayName(),
                user.emailVerified(),
                tenantId.value().toString(),
                membership.role(),
                tenantMembershipRepository.findPermissionsForRole(membership.role())
        );
    }
}
