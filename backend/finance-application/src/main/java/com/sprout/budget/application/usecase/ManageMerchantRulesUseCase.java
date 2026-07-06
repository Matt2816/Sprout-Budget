package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.CreateMerchantRuleCommand;
import com.sprout.budget.application.command.UpdateMerchantRuleCommand;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MatchType;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.service.MerchantCategorizationService;
import com.sprout.budget.domain.tenant.TenantId;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

public class ManageMerchantRulesUseCase {

    private final TenantContextPort tenantContext;
    private final MerchantRuleRepository merchantRuleRepository;
    private final CategoryRepository categoryRepository;
    private final MerchantCategorizationService categorizationService;

    public ManageMerchantRulesUseCase(
            TenantContextPort tenantContext,
            MerchantRuleRepository merchantRuleRepository,
            CategoryRepository categoryRepository,
            MerchantCategorizationService categorizationService
    ) {
        this.tenantContext = tenantContext;
        this.merchantRuleRepository = merchantRuleRepository;
        this.categoryRepository = categoryRepository;
        this.categorizationService = categorizationService;
    }

    public List<MerchantRule> list() {
        return merchantRuleRepository.findActiveForTenant(tenantContext.currentTenantId());
    }

    public List<MerchantRule> listAll() {
        return merchantRuleRepository.findAllForTenant(tenantContext.currentTenantId());
    }

    public Optional<MerchantRule> get(String ruleId) {
        return merchantRuleRepository.findByIdIncludingGlobal(MerchantRuleId.parse(ruleId));
    }

    public MerchantRule create(CreateMerchantRuleCommand command) {
        TenantId tenantId = tenantContext.currentTenantId();
        CategoryId categoryId = CategoryId.parse(command.categoryId());

        if (categoryRepository.findById(tenantId, categoryId).isEmpty()) {
            throw new IllegalArgumentException("Category not found");
        }

        MatchType matchType = command.matchType() != null
                ? command.matchType()
                : categorizationService.suggestMatchType(command.pattern());

        String normalizedPattern = categorizationService.normalizePattern(command.pattern());

        MerchantRule rule = new MerchantRule(
                MerchantRuleId.generate(),
                tenantId,
                command.pattern().trim(),
                normalizedPattern,
                matchType,
                categoryId,
                command.priority(),
                true,
                Instant.now()
        );

        return merchantRuleRepository.save(rule);
    }

    public Optional<MerchantRule> update(String ruleId, UpdateMerchantRuleCommand command) {
        Optional<MerchantRule> existingOpt = merchantRuleRepository.findByIdIncludingGlobal(
                MerchantRuleId.parse(ruleId)
        );
        if (existingOpt.isEmpty()) {
            return Optional.empty();
        }

        MerchantRule existing = existingOpt.get();
        MerchantRule updated = existing;

        if (command.pattern() != null && !command.pattern().isBlank()) {
            String normalizedPattern = categorizationService.normalizePattern(command.pattern());
            MatchType matchType = command.matchType() != null
                    ? command.matchType()
                    : categorizationService.suggestMatchType(command.pattern());
            updated = updated.withPattern(command.pattern().trim(), normalizedPattern);
            if (command.matchType() != null) {
                updated = updated.withMatchType(matchType);
            }
        } else if (command.matchType() != null) {
            updated = updated.withMatchType(command.matchType());
        }

        if (command.categoryId() != null && !command.categoryId().isBlank()) {
            CategoryId categoryId = CategoryId.parse(command.categoryId());
            TenantId tenantId = tenantContext.currentTenantId();
            if (categoryRepository.findById(tenantId, categoryId).isEmpty()) {
                throw new IllegalArgumentException("Category not found");
            }
            updated = updated.withCategoryId(categoryId);
        }

        if (command.priority() != null) {
            updated = updated.withPriority(command.priority());
        }

        if (command.enabled() != null) {
            updated = updated.withEnabled(command.enabled());
        }

        return Optional.of(merchantRuleRepository.save(updated));
    }

    public boolean delete(String ruleId) {
        return merchantRuleRepository.delete(MerchantRuleId.parse(ruleId));
    }
}
