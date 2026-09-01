package com.sprout.budget.application.usecase;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MatchType;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.service.MerchantCategorizationService;
import com.sprout.budget.domain.service.MerchantNormalizer;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Creates tenant merchant rules when a user manually categorizes an uncategorized transaction,
 * then backfills other review-queue transactions that match the new rule.
 */
public class LearnMerchantRuleUseCase {

    private static final Logger log = LoggerFactory.getLogger(LearnMerchantRuleUseCase.class);
    private static final int MIN_PATTERN_LENGTH = 4;
    private static final int DEFAULT_PRIORITY = 100;
    private static final int BACKFILL_PAGE_SIZE = 100;

    private final MerchantRuleRepository merchantRuleRepository;
    private final TransactionRepository transactionRepository;
    private final MerchantNormalizer merchantNormalizer;
    private final MerchantCategorizationService categorizationService;

    public LearnMerchantRuleUseCase(
            MerchantRuleRepository merchantRuleRepository,
            TransactionRepository transactionRepository,
            MerchantNormalizer merchantNormalizer,
            MerchantCategorizationService categorizationService
    ) {
        this.merchantRuleRepository = merchantRuleRepository;
        this.transactionRepository = transactionRepository;
        this.merchantNormalizer = merchantNormalizer;
        this.categorizationService = categorizationService;
    }

    public Optional<MerchantRule> learnFromCategorization(
            TenantId tenantId,
            MerchantName merchant,
            CategoryId categoryId,
            boolean wasUncategorized
    ) {
        if (!wasUncategorized) {
            return Optional.empty();
        }

        String pattern = derivePattern(merchant);
        if (pattern.length() < MIN_PATTERN_LENGTH) {
            return Optional.empty();
        }

        String normalizedPattern = categorizationService.normalizePattern(pattern);

        List<MerchantRule> existingRules = merchantRuleRepository.findActiveForTenant(tenantId);
        if (hasMatchingTenantRule(existingRules, normalizedPattern, categoryId)) {
            return Optional.empty();
        }

        MatchType matchType = categorizationService.suggestMatchType(pattern);

        MerchantRule rule = new MerchantRule(
                MerchantRuleId.generate(),
                tenantId,
                pattern,
                normalizedPattern,
                matchType,
                categoryId,
                DEFAULT_PRIORITY,
                true,
                Instant.now()
        );

        MerchantRule saved = merchantRuleRepository.save(rule);
        log.info(
                "Merchant rule learned tenant={} ruleId={} pattern={} categoryId={}",
                tenantId,
                saved.id().value(),
                saved.pattern(),
                categoryId.value()
        );

        backfillUncategorizedTransactions(tenantId);
        return Optional.of(saved);
    }

    private String derivePattern(MerchantName merchant) {
        return merchantNormalizer.normalize(merchant.raw()).trim();
    }

    private boolean hasMatchingTenantRule(
            List<MerchantRule> rules,
            String normalizedPattern,
            CategoryId categoryId
    ) {
        return rules.stream()
                .filter(rule -> !rule.isGlobal())
                .anyMatch(rule -> rule.normalizedPattern().equalsIgnoreCase(normalizedPattern)
                        && rule.categoryId().equals(categoryId));
    }

    private void backfillUncategorizedTransactions(TenantId tenantId) {
        List<MerchantRule> rules = merchantRuleRepository.findActiveForTenant(tenantId);
        LocalDate cursorDate = null;
        TransactionId cursorId = null;
        var backfilled = 0;

        while (true) {
            List<Transaction> page = transactionRepository.findNeedsReviewPage(
                    tenantId,
                    null,
                    null,
                    cursorDate,
                    cursorId,
                    BACKFILL_PAGE_SIZE
            );
            if (page.isEmpty()) {
                break;
            }

            for (Transaction transaction : page) {
                Optional<CategoryId> matchedCategory = categorizationService.categorize(
                        transaction.merchant(),
                        rules
                );
                if (matchedCategory.isPresent()) {
                    transactionRepository.save(transaction.withCategory(matchedCategory.get()));
                    backfilled++;
                }
            }

            if (page.size() < BACKFILL_PAGE_SIZE) {
                break;
            }

            Transaction last = page.get(page.size() - 1);
            cursorDate = last.transactionDate();
            cursorId = last.id();
        }

        if (backfilled > 0) {
            log.info("Backfilled categories for {} review-queue transactions tenant={}", backfilled, tenantId);
        }
    }
}
