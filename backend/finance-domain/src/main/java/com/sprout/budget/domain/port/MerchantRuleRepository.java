package com.sprout.budget.domain.port;

import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.tenant.TenantId;

import java.util.List;
import java.util.Optional;

public interface MerchantRuleRepository {

    List<MerchantRule> findActiveForTenant(TenantId tenantId);

    Optional<MerchantRule> findById(TenantId tenantId, MerchantRuleId ruleId);

    MerchantRule save(MerchantRule rule);

    List<MerchantRule> findAllForTenant(TenantId tenantId);

    Optional<MerchantRule> findByIdIncludingGlobal(MerchantRuleId ruleId);

    boolean delete(MerchantRuleId ruleId);
}
