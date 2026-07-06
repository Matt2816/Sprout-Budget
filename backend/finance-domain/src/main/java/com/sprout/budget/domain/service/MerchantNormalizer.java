package com.sprout.budget.domain.service;

import com.sprout.budget.domain.merchant.config.AbbreviationMappingDefinition;
import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import com.sprout.budget.domain.merchant.config.NormalizationRuleDefinition;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

/**
 * Rule-driven merchant normalization pipeline.
 * Ported from Finance-Manager {@code analytics.merchant.MerchantNormalizer}.
 */
public final class MerchantNormalizer {

    private final List<CompiledRule> compiledRules;
    private final Map<String, String> abbreviationMap;
    private final BrandCanonicalizer brandCanonicalizer;

    public MerchantNormalizer(MerchantRulePack rulePack) {
        this(
                rulePack.normalizationRules(),
                rulePack.abbreviationMappings(),
                new BrandCanonicalizer(rulePack.brandRules())
        );
    }

    public MerchantNormalizer(
            List<NormalizationRuleDefinition> normalizationRules,
            List<AbbreviationMappingDefinition> abbreviationMappings,
            BrandCanonicalizer brandCanonicalizer
    ) {
        List<CompiledRule> rules = new ArrayList<>();
        List<NormalizationRuleDefinition> sortedRules = new ArrayList<>(normalizationRules);
        sortedRules.sort(Comparator.comparingInt(NormalizationRuleDefinition::priority));
        for (NormalizationRuleDefinition rule : sortedRules) {
            try {
                rules.add(new CompiledRule(
                        rule.ruleName(),
                        Pattern.compile(rule.pattern()),
                        rule.replacement(),
                        rule.priority()
                ));
            } catch (Exception ignored) {
                // Skip invalid patterns
            }
        }

        this.compiledRules = List.copyOf(rules);
        this.abbreviationMap = abbreviationMappings.stream()
                .collect(Collectors.toUnmodifiableMap(
                        AbbreviationMappingDefinition::abbreviation,
                        AbbreviationMappingDefinition::expansion
                ));
        this.brandCanonicalizer = brandCanonicalizer;
    }

    /**
     * Base normalization: uppercase, regex cleanup, abbreviation expansion.
     * Does not apply brand-family canonicalization.
     */
    public String baseNormalize(String raw) {
        if (raw == null || raw.isBlank()) {
            return "";
        }

        String result = raw.toUpperCase().trim().replace('\u202f', ' ');

        for (CompiledRule rule : compiledRules) {
            result = rule.pattern().matcher(result).replaceAll(rule.replacement());
        }

        result = expandAbbreviations(result);
        return normalizeSpace(result);
    }

    /**
     * Full normalization including brand-family canonicalization.
     */
    public String normalize(String raw) {
        String base = baseNormalize(raw);
        if (base.isEmpty()) {
            return base;
        }
        return brandCanonicalizer.canonicalize(base);
    }

    private String expandAbbreviations(String input) {
        String[] tokens = input.split("\\s+");
        StringBuilder builder = new StringBuilder();
        for (String token : tokens) {
            if (!builder.isEmpty()) {
                builder.append(' ');
            }
            builder.append(abbreviationMap.getOrDefault(token, token));
        }
        return builder.toString();
    }

    private static String normalizeSpace(String input) {
        return input.trim().replaceAll("\\s+", " ");
    }

    private record CompiledRule(String name, Pattern pattern, String replacement, int priority) {}
}
