package com.sprout.budget.domain.service;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MatchType;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import com.sprout.budget.domain.transaction.MerchantName;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class MerchantCategorizationServiceTest {

    private final MerchantCategorizationService service =
            new MerchantCategorizationService(new MerchantNormalizer(MerchantRulePack.loadDefaults()));

    @Test
    void matchesRegexRuleOnRawAndNormalizedText() {
        CategoryId dining = CategoryId.of(UUID.fromString("10000000-0000-0000-0000-000000000002"));

        List<MerchantRule> rules = List.of(
                rule("(?i)wendys|mcdonald", dining, 10, MatchType.REGEX)
        );

        MerchantName merchant = MerchantName.of("Wendys 6758", "WENDYS");
        CategoryId result = service.categorize(merchant, rules).orElseThrow();

        assertEquals(dining, result);
    }

    @Test
    void returnsEmptyWhenNoRuleMatches() {
        assertTrue(service.categorize(
                MerchantName.of("Unknown Shop", "UNKNOWN SHOP"),
                List.of()
        ).isEmpty());
    }

    @Test
    void doesNotTreatMerchantNameWithUnclosedParenthesisAsRegex() {
        assertEquals(MatchType.CONTAINS, service.suggestMatchType("ZEHRS - (NIAGARA FOOD PLU"));
    }

    @Test
    void stillSuggestsRegexForIntentionalAlternationPatterns() {
        assertEquals(MatchType.REGEX, service.suggestMatchType("(?i)costco|loblaws|sobeys"));
    }

    @Test
    void invalidRegexRuleDoesNotThrowAndFallsBackToContains() {
        CategoryId groceries = CategoryId.of(UUID.fromString("10000000-0000-0000-0000-000000000001"));
        List<MerchantRule> rules = List.of(
                rule("ZEHRS - (NIAGARA FOOD PLU", groceries, 10, MatchType.REGEX)
        );
        MerchantName merchant = MerchantName.of(
                "ZEHRS - (NIAGARA FOOD PLU 123",
                "ZEHRS NIAGARA FOOD PLU"
        );

        CategoryId result = assertDoesNotThrow(() -> service.categorize(merchant, rules).orElseThrow());
        assertEquals(groceries, result);
    }

    private static MerchantRule rule(String pattern, CategoryId categoryId, int priority, MatchType type) {
        return new MerchantRule(
                MerchantRuleId.generate(),
                null,
                pattern,
                pattern,
                type,
                categoryId,
                priority,
                true,
                Instant.now()
        );
    }
}
