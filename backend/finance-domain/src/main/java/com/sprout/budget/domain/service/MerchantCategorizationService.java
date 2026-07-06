package com.sprout.budget.domain.service;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MatchType;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.transaction.MerchantName;
import java.util.Comparator;
import java.util.List;
import java.util.Optional;
import java.util.regex.Pattern;

public final class MerchantCategorizationService {

    private final MerchantNormalizer merchantNormalizer;

    public MerchantCategorizationService(MerchantNormalizer merchantNormalizer) {
        this.merchantNormalizer = merchantNormalizer;
    }

    public Optional<CategoryId> categorize(MerchantName merchant, List<MerchantRule> rules) {

        String searchText = merchant.raw() + " " + merchant.normalized();

        return rules.stream()
                .filter(MerchantRule::enabled)
                .sorted(Comparator.comparingInt(MerchantRule::priority))
                .filter(rule -> matches(rule, merchant, searchText))
                .map(MerchantRule::categoryId)
                .findFirst();

    }



    public String normalizePattern(String pattern) {
        return merchantNormalizer.normalize(pattern);
    }



    private boolean matches(MerchantRule rule, MerchantName merchant, String searchText) {

        return switch (rule.matchType()) {

            case EXACT -> merchant.normalized().equalsIgnoreCase(rule.normalizedPattern());

            case CONTAINS -> searchText.toLowerCase().contains(rule.normalizedPattern().toLowerCase());

            case STARTS_WITH -> merchant.normalized().toLowerCase().startsWith(rule.normalizedPattern().toLowerCase());

            case REGEX -> Pattern.compile(rule.pattern()).matcher(searchText).find();

        };

    }



    public MatchType suggestMatchType(String pattern) {

        if (pattern.contains("(") || pattern.contains("|") || pattern.startsWith("(?i)")) {
            return MatchType.REGEX;
        }

        String normalized = merchantNormalizer.normalize(pattern);

        if (normalized.length() <= 4) {
            return MatchType.EXACT;
        }
        return MatchType.CONTAINS;
    }
}

