package com.sprout.budget.domain.merchant;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.tenant.TenantId;

import java.time.Instant;
import java.util.Objects;
import java.util.Optional;

public final class MerchantRule {

    private final MerchantRuleId id;
    private final TenantId tenantId;
    private final String pattern;
    private final String normalizedPattern;
    private final MatchType matchType;
    private final CategoryId categoryId;
    private final int priority;
    private final boolean enabled;
    private final Instant createdAt;

    public MerchantRule(
            MerchantRuleId id,
            TenantId tenantId,
            String pattern,
            String normalizedPattern,
            MatchType matchType,
            CategoryId categoryId,
            int priority,
            boolean enabled,
            Instant createdAt
    ) {
        this.id = Objects.requireNonNull(id);
        this.tenantId = tenantId;
        this.pattern = Objects.requireNonNull(pattern);
        this.normalizedPattern = Objects.requireNonNull(normalizedPattern);
        this.matchType = Objects.requireNonNull(matchType);
        this.categoryId = Objects.requireNonNull(categoryId);
        this.priority = priority;
        this.enabled = enabled;
        this.createdAt = Objects.requireNonNull(createdAt);
    }

    public MerchantRuleId id() {
        return id;
    }

    public Optional<TenantId> tenantId() {
        return Optional.ofNullable(tenantId);
    }

    public String pattern() {
        return pattern;
    }

    public String normalizedPattern() {
        return normalizedPattern;
    }

    public MatchType matchType() {
        return matchType;
    }

    public CategoryId categoryId() {
        return categoryId;
    }

    public int priority() {
        return priority;
    }

    public boolean enabled() {
        return enabled;
    }

    public Instant createdAt() {
        return createdAt;
    }

    public boolean isGlobal() {
        return tenantId == null;
    }

    public MerchantRule withPattern(String newPattern, String newNormalizedPattern) {
        return new MerchantRule(
                id, tenantId, newPattern, newNormalizedPattern, matchType, categoryId, priority, enabled, createdAt
        );
    }

    public MerchantRule withMatchType(MatchType newMatchType) {
        return new MerchantRule(
                id, tenantId, pattern, normalizedPattern, newMatchType, categoryId, priority, enabled, createdAt
        );
    }

    public MerchantRule withCategoryId(CategoryId newCategoryId) {
        return new MerchantRule(
                id, tenantId, pattern, normalizedPattern, matchType, newCategoryId, priority, enabled, createdAt
        );
    }

    public MerchantRule withPriority(int newPriority) {
        return new MerchantRule(
                id, tenantId, pattern, normalizedPattern, matchType, categoryId, newPriority, enabled, createdAt
        );
    }

    public MerchantRule withEnabled(boolean newEnabled) {
        return new MerchantRule(
                id, tenantId, pattern, normalizedPattern, matchType, categoryId, priority, newEnabled, createdAt
        );
    }
}
