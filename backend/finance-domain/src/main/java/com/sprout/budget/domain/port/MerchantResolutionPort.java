package com.sprout.budget.domain.port;

import com.sprout.budget.domain.merchant.ResolvedMerchant;
import com.sprout.budget.domain.tenant.TenantId;

import java.util.Optional;

/**
 * TODO — fuzzy merchant resolution via catalog + pg_trgm.
 * Implementations use {@code merchants} and {@code merchant_aliases} tables.
 */
public interface MerchantResolutionPort {

    Optional<ResolvedMerchant> resolve(TenantId tenantId, String rawDescription);
}
