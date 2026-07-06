package com.sprout.budget.domain.merchant.config;

import java.util.List;

public record MerchantRulePack(
        List<NormalizationRuleDefinition> normalizationRules,
        List<AbbreviationMappingDefinition> abbreviationMappings,
        List<BrandRuleDefinition> brandRules,
        List<CategoryDefinition> categories,
        List<MerchantCategoryRuleDefinition> categoryRules
) {
    public static MerchantRulePack loadDefaults() {
        return MerchantYamlLoader.loadFromClasspath();
    }
}
