package com.sprout.budget.adapters.persistence.mapper;

import com.sprout.budget.adapters.persistence.entity.IdentityEntity;
import com.sprout.budget.adapters.persistence.entity.RefreshTokenEntity;
import com.sprout.budget.adapters.persistence.entity.UserEntity;
import com.sprout.budget.adapters.persistence.entity.UserTenantEntity;
import com.sprout.budget.domain.auth.Identity;
import com.sprout.budget.domain.auth.IdentityId;
import com.sprout.budget.domain.auth.IdentityProvider;
import com.sprout.budget.domain.auth.RefreshToken;
import com.sprout.budget.domain.auth.RefreshTokenId;
import com.sprout.budget.domain.auth.RoleName;
import com.sprout.budget.domain.auth.TenantMembership;
import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.auth.UserStatus;
import com.sprout.budget.domain.tenant.TenantId;

public final class AuthPersistenceMapper {

    private AuthPersistenceMapper() {
    }

    public static User toDomain(UserEntity entity) {
        return new User(
                UserId.of(entity.getId()),
                entity.getEmail(),
                entity.getDisplayName(),
                entity.isEmailVerified(),
                UserStatus.valueOf(entity.getStatus()),
                entity.getTokensValidAfter(),
                entity.getCreatedAt(),
                entity.getUpdatedAt()
        );
    }

    public static UserEntity toEntity(User user) {
        UserEntity entity = new UserEntity();
        entity.setId(user.id().value());
        entity.setEmail(user.email());
        entity.setDisplayName(user.displayName());
        entity.setEmailVerified(user.emailVerified());
        entity.setStatus(user.status().name());
        entity.setTokensValidAfter(user.tokensValidAfter());
        entity.setCreatedAt(user.createdAt());
        entity.setUpdatedAt(user.updatedAt());
        return entity;
    }

    public static Identity toDomain(IdentityEntity entity) {
        return new Identity(
                IdentityId.of(entity.getId()),
                UserId.of(entity.getUserId()),
                IdentityProvider.valueOf(entity.getProvider()),
                entity.getProviderSubject(),
                entity.getPasswordHash(),
                entity.getCreatedAt()
        );
    }

    public static IdentityEntity toEntity(Identity identity) {
        IdentityEntity entity = new IdentityEntity();
        entity.setId(identity.id().value());
        entity.setUserId(identity.userId().value());
        entity.setProvider(identity.provider().name());
        entity.setProviderSubject(identity.providerSubject());
        entity.setPasswordHash(identity.passwordHash());
        entity.setCreatedAt(identity.createdAt());
        return entity;
    }

    public static RefreshToken toDomain(RefreshTokenEntity entity) {
        return new RefreshToken(
                RefreshTokenId.of(entity.getId()),
                UserId.of(entity.getUserId()),
                entity.getFamilyId(),
                entity.getTokenHash(),
                entity.getDeviceInfo(),
                entity.getIssuedAt(),
                entity.getExpiresAt(),
                entity.getRevokedAt()
        );
    }

    public static RefreshTokenEntity toEntity(RefreshToken token) {
        RefreshTokenEntity entity = new RefreshTokenEntity();
        entity.setId(token.id().value());
        entity.setUserId(token.userId().value());
        entity.setFamilyId(token.familyId());
        entity.setTokenHash(token.tokenHash());
        entity.setDeviceInfo(token.deviceInfo());
        entity.setIssuedAt(token.issuedAt());
        entity.setExpiresAt(token.expiresAt());
        entity.setRevokedAt(token.revokedAt());
        return entity;
    }

    public static TenantMembership toDomain(UserTenantEntity entity, RoleName role) {
        return new TenantMembership(
                UserId.of(entity.getUserId()),
                TenantId.of(entity.getTenantId()),
                role,
                entity.getCreatedAt()
        );
    }

    public static UserTenantEntity toEntity(TenantMembership membership, short roleId) {
        UserTenantEntity entity = new UserTenantEntity();
        entity.setUserId(membership.userId().value());
        entity.setTenantId(membership.tenantId().value());
        entity.setRoleId(roleId);
        entity.setCreatedAt(membership.createdAt());
        return entity;
    }
}
