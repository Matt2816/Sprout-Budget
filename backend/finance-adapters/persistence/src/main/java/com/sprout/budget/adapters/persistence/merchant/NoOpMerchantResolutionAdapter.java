package com.sprout.budget.adapters.persistence.merchant;

import com.sprout.budget.domain.merchant.ResolvedMerchant;
import com.sprout.budget.domain.port.MerchantResolutionPort;
import com.sprout.budget.domain.tenant.TenantId;
import org.springframework.stereotype.Repository;
import java.util.Optional;

@Repository
public class NoOpMerchantResolutionAdapter implements MerchantResolutionPort {

    @Override
    public Optional<ResolvedMerchant> resolve(TenantId tenantId, String rawDescription) {
        return Optional.empty();
    }
}
