package com.sprout.budget.domain.service;

import com.sprout.budget.domain.merchant.config.BrandRuleDefinition;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.regex.Pattern;

/**
 * Maps normalized merchant strings to canonical brand names.
 * Ported from Finance-Manager {@code BrandCanonicalizer}.
 */
public final class BrandCanonicalizer {

    private final List<CompiledBrandRule> compiledRules;

    public BrandCanonicalizer(List<BrandRuleDefinition> rules) {
        List<CompiledBrandRule> compiled = new ArrayList<>();
        for (BrandRuleDefinition rule : rules) {
            try {
                compiled.add(new CompiledBrandRule(
                        Pattern.compile(rule.pattern()),
                        rule.canonical(),
                        rule.priority()
                ));
            } catch (Exception ignored) {
                // Skip invalid patterns
            }
        }
        compiled.sort(Comparator.comparingInt(CompiledBrandRule::priority));
        this.compiledRules = List.copyOf(compiled);
    }

    public String canonicalize(String normalizedInput) {
        if (normalizedInput == null || normalizedInput.isBlank()) {
            return "";
        }
        for (CompiledBrandRule rule : compiledRules) {
            if (rule.pattern().matcher(normalizedInput).lookingAt()) {
                return rule.canonicalName();
            }
        }
        return normalizedInput;
    }

    private record CompiledBrandRule(Pattern pattern, String canonicalName, int priority) {}
}
