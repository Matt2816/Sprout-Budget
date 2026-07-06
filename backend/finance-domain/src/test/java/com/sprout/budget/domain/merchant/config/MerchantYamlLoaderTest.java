package com.sprout.budget.domain.merchant.config;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class MerchantYamlLoaderTest {

    @Test
    void loadsDefaultRulePackFromClasspath() {
        MerchantRulePack pack = MerchantRulePack.loadDefaults();

        assertFalse(pack.normalizationRules().isEmpty());
        assertFalse(pack.abbreviationMappings().isEmpty());
        assertFalse(pack.brandRules().isEmpty());
        assertFalse(pack.categories().isEmpty());
        assertFalse(pack.categoryRules().isEmpty());
        assertTrue(pack.categoryRules().stream().anyMatch(rule -> "dining".equals(rule.categorySlug())));
    }
}
