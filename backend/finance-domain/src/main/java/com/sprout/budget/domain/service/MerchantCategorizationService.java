package com.sprout.budget.domain.service;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MatchType;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.transaction.MerchantName;
import java.util.Comparator;
import java.util.List;
import java.util.Optional;
import java.util.regex.Pattern;
import java.util.regex.PatternSyntaxException;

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

            case REGEX -> matchesRegex(rule, searchText);

        };

    }

    /**
     * Learned merchant names often contain parentheses (store locations). Those are not
     * regex. Only treat a pattern as regex when it compiles and looks intentional.
     */
    public MatchType suggestMatchType(String pattern) {
        if (looksLikeIntentionalRegex(pattern) && isValidRegex(pattern)) {
            return MatchType.REGEX;
        }

        String normalized = merchantNormalizer.normalize(pattern);

        if (normalized.length() <= 4) {
            return MatchType.EXACT;
        }
        return MatchType.CONTAINS;
    }

    private boolean matchesRegex(MerchantRule rule, String searchText) {
        try {
            return Pattern.compile(rule.pattern()).matcher(searchText).find();
        } catch (PatternSyntaxException ignored) {
            return searchText.toLowerCase().contains(rule.normalizedPattern().toLowerCase());
        }
    }

    private static boolean looksLikeIntentionalRegex(String pattern) {
        return pattern.startsWith("(?i)") || pattern.contains("|");
    }

    private static boolean isValidRegex(String pattern) {
        try {
            Pattern.compile(pattern);
            return true;
        } catch (PatternSyntaxException ignored) {
            return false;
        }
    }
}

