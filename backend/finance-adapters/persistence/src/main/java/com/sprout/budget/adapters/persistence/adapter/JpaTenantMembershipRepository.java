package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.RoleJpaRepository;
import com.sprout.budget.adapters.persistence.jpa.UserTenantJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.AuthPersistenceMapper;
import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.port.TenantMembershipRepository;
import com.sprout.budget.domain.tenant.TenantId;
import java.util.HashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import org.springframework.stereotype.Repository;

@Repository
public class JpaTenantMembershipRepository implements TenantMembershipRepository {

    private final UserTenantJpaRepository userTenantJpaRepository;
    private final RoleJpaRepository roleJpaRepository;

    public JpaTenantMembershipRepository(
            UserTenantJpaRepository userTenantJpaRepository,
            RoleJpaRepository roleJpaRepository
    ) {
        this.userTenantJpaRepository = userTenantJpaRepository;
        this.roleJpaRepository = roleJpaRepository;
    }

    @Override
    public TenantMembership save(TenantMembership membership) {
        short roleId = roleJpaRepository.findByName(membership.role().name())
                .orElseThrow(() -> new IllegalStateException("Role not found: " + membership.role()))
                .getId();
        return AuthPersistenceMapper.toDomain(
                userTenantJpaRepository.save(AuthPersistenceMapper.toEntity(membership, roleId)),
                membership.role()
        );
    }

    @Override
    public Optional<TenantMembership> findByUserAndTenant(UserId userId, TenantId tenantId) {
        return userTenantJpaRepository.findByUserIdAndTenantId(userId.value(), tenantId.value())
                .map(entity -> AuthPersistenceMapper.toDomain(entity, resolveRole(entity.getRoleId())));
    }

    @Override
    public Optional<TenantMembership> findPrimaryForUser(UserId userId) {
        return userTenantJpaRepository.findPrimaryForUser(userId.value())
                .map(entity -> AuthPersistenceMapper.toDomain(entity, resolveRole(entity.getRoleId())));
    }

    @Override
    public List<TenantMembership> findAllForUser(UserId userId) {
        return userTenantJpaRepository.findByUserId(userId.value()).stream()
                .map(entity -> AuthPersistenceMapper.toDomain(entity, resolveRole(entity.getRoleId())))
                .toList();
    }

    @Override
    public Set<String> findPermissionsForRole(RoleName role) {
        return new HashSet<>(roleJpaRepository.findPermissionNamesByRoleName(role.name()));
    }

    private RoleName resolveRole(short roleId) {
        return roleJpaRepository.findById(roleId)
                .map(entity -> RoleName.valueOf(entity.getName()))
                .orElse(RoleName.USER);
    }
}
