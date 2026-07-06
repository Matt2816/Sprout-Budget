package com.sprout.budget.domain.merchant.config;

import org.yaml.snakeyaml.Yaml;

import java.io.InputStream;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;

/**
 * Pure-Java YAML loader for merchant intelligence rule packs (no Spring).
 */
public final class MerchantYamlLoader {

    private static final String NORMALIZATION_RULES = "/merchant/normalization-rules.yml";
    private static final String ABBREVIATION_MAPPINGS = "/merchant/abbreviation-mappings.yml";
    private static final String BRAND_RULES = "/merchant/merchant-brand-rules.yml";
    private static final String MERCHANT_RULES = "/merchant/merchant-rules.yml";

    private MerchantYamlLoader() {}

    public static MerchantRulePack loadFromClasspath() {
        return new MerchantRulePack(
                loadNormalizationRules(),
                loadAbbreviationMappings(),
                loadBrandRules(),
                loadCategoryDefinitions(),
                loadCategoryRules()
        );
    }

    @SuppressWarnings("unchecked")
    public static List<NormalizationRuleDefinition> loadNormalizationRules() {
        Map<String, Object> root = loadYaml(NORMALIZATION_RULES);
        List<Map<String, Object>> rules = (List<Map<String, Object>>) root.get("normalizationRules");
        if (rules == null) {
            return List.of();
        }

        List<NormalizationRuleDefinition> definitions = new ArrayList<>();
        for (Map<String, Object> rule : rules) {
            definitions.add(new NormalizationRuleDefinition(
                    stringValue(rule.get("ruleName")),
                    stringValue(rule.get("pattern")),
                    stringValue(rule.get("replacement")),
                    intValue(rule.get("priority"))
            ));
        }
        definitions.sort(Comparator.naturalOrder());
        return List.copyOf(definitions);
    }

    @SuppressWarnings("unchecked")
    public static List<AbbreviationMappingDefinition> loadAbbreviationMappings() {
        Map<String, Object> root = loadYaml(ABBREVIATION_MAPPINGS);
        List<Map<String, Object>> mappings = (List<Map<String, Object>>) root.get("abbreviationMappings");
        if (mappings == null) {
            return List.of();
        }

        List<AbbreviationMappingDefinition> definitions = new ArrayList<>();
        for (Map<String, Object> mapping : mappings) {
            definitions.add(new AbbreviationMappingDefinition(
                    stringValue(mapping.get("abbreviation")),
                    stringValue(mapping.get("expansion"))
            ));
        }
        return List.copyOf(definitions);
    }

    @SuppressWarnings("unchecked")
    public static List<BrandRuleDefinition> loadBrandRules() {
        Map<String, Object> root = loadYaml(BRAND_RULES);
        List<Map<String, Object>> rules = (List<Map<String, Object>>) root.get("brandRules");
        if (rules == null) {
            return List.of();
        }

        List<BrandRuleDefinition> definitions = new ArrayList<>();
        for (Map<String, Object> rule : rules) {
            definitions.add(new BrandRuleDefinition(
                    stringValue(rule.get("pattern")),
                    stringValue(rule.get("canonical")),
                    intValue(rule.get("priority"))
            ));
        }
        definitions.sort(Comparator.naturalOrder());
        return List.copyOf(definitions);
    }

    @SuppressWarnings("unchecked")
    public static List<CategoryDefinition> loadCategoryDefinitions() {
        Map<String, Object> root = loadYaml(MERCHANT_RULES);
        List<Map<String, Object>> categories = (List<Map<String, Object>>) root.get("categories");
        if (categories == null) {
            return List.of();
        }

        List<CategoryDefinition> definitions = new ArrayList<>();
        for (Map<String, Object> category : categories) {
            definitions.add(new CategoryDefinition(
                    stringValue(category.get("slug")),
                    stringValue(category.get("displayName"))
            ));
        }
        return List.copyOf(definitions);
    }

    @SuppressWarnings("unchecked")
    public static List<MerchantCategoryRuleDefinition> loadCategoryRules() {
        Map<String, Object> root = loadYaml(MERCHANT_RULES);
        List<Map<String, Object>> rules = (List<Map<String, Object>>) root.get("rules");
        if (rules == null) {
            return List.of();
        }

        List<MerchantCategoryRuleDefinition> definitions = new ArrayList<>();
        for (Map<String, Object> rule : rules) {
            definitions.add(new MerchantCategoryRuleDefinition(
                    stringValue(rule.get("pattern")),
                    stringValue(rule.get("category")),
                    intValue(rule.get("priority"))
            ));
        }
        definitions.sort(Comparator.naturalOrder());
        return List.copyOf(definitions);
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> loadYaml(String resourcePath) {
        InputStream input = MerchantYamlLoader.class.getResourceAsStream(resourcePath);
        if (input == null) {
            throw new IllegalStateException("Missing merchant rule resource: " + resourcePath);
        }
        Yaml yaml = new Yaml();
        Object loaded = yaml.load(input);
        if (!(loaded instanceof Map<?, ?> map)) {
            throw new IllegalStateException("Invalid YAML root in " + resourcePath);
        }
        return (Map<String, Object>) map;
    }

    private static String stringValue(Object value) {
        return value == null ? "" : value.toString();
    }

    private static int intValue(Object value) {
        if (value instanceof Number number) {
            return number.intValue();
        }
        if (value == null) {
            return 0;
        }
        return Integer.parseInt(value.toString());
    }
}
