package com.sprout.budget.domain.port;

import com.sprout.budget.domain.tenant.TenantId;

import java.time.Instant;
import java.util.Optional;

public interface IdempotencyKeyRepository {

    Optional<String> findResponse(TenantId tenantId, String key, String endpoint);

    void save(TenantId tenantId, String key, String endpoint, String responseBody, Instant expiresAt);
}
