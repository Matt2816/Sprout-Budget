package com.sprout.budget.application.config;

import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import com.sprout.budget.domain.service.DedupeService;
import com.sprout.budget.domain.service.MerchantCategorizationService;
import com.sprout.budget.domain.service.MerchantNormalizer;

public final class DomainServices {

    private static final MerchantRulePack DEFAULT_RULE_PACK = MerchantRulePack.loadDefaults();
    private DomainServices() {}

    public static MerchantRulePack defaultRulePack() {
        return DEFAULT_RULE_PACK;
    }

    public static MerchantNormalizer merchantNormalizer() {
        return new MerchantNormalizer(DEFAULT_RULE_PACK);
    }

    public static DedupeService dedupeService(MerchantNormalizer normalizer) {
        return new DedupeService(normalizer);
    }

    public static MerchantCategorizationService categorizationService(MerchantNormalizer normalizer) {
        return new MerchantCategorizationService(normalizer);
    }
}

