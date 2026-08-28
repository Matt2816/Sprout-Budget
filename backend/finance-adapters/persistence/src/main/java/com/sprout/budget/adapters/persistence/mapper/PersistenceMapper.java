package com.sprout.budget.adapters.persistence.mapper;

import com.sprout.budget.adapters.persistence.entity.CategoryEntity;
import com.sprout.budget.adapters.persistence.entity.MerchantRuleEntity;
import com.sprout.budget.adapters.persistence.entity.TransactionEntity;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MatchType;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.TransactionSource;

import java.math.BigDecimal;
import java.util.Currency;

public final class PersistenceMapper {

    private PersistenceMapper() {}

    public static Transaction toDomain(TransactionEntity entity) {
        Transaction.Builder builder = Transaction.builder()
                .id(TransactionId.of(entity.getId()))
                .tenantId(TenantId.of(entity.getTenantId()))
                .amount(new Money(entity.getAmount(), Currency.getInstance(entity.getCurrency())))
                .description(entity.getDescription())
                .merchant(MerchantName.of(entity.getRawMerchant(), entity.getNormalizedMerchant()))
                .transactionDate(entity.getTransactionDate())
                .source(TransactionSource.valueOf(entity.getSource()))
                .confidenceLevel(ConfidenceLevel.valueOf(entity.getConfidenceLevel()))
                .dedupeFingerprint(new DedupeFingerprint(entity.getDedupeFingerprint()))
                .externalId(entity.getExternalId())
                .location(entity.getLocation())
                .cardType(entity.getCardType())
                .createdAt(entity.getCreatedAt())
                .updatedAt(entity.getUpdatedAt());

        if (entity.getAccountId() != null) {
            builder.accountId(entity.getAccountId());
        }
        if (entity.getCategoryId() != null) {
            builder.categoryId(CategoryId.of(entity.getCategoryId()));
        }
        if (entity.getWalletLegacyFingerprint() != null) {
            builder.walletLegacyFingerprint(new DedupeFingerprint(entity.getWalletLegacyFingerprint()));
        }

        return builder.build();
    }

    public static TransactionEntity toEntity(Transaction transaction) {
        TransactionEntity entity = new TransactionEntity();
        entity.setId(transaction.id().value());
        entity.setTenantId(transaction.tenantId().value());
        transaction.accountId().ifPresent(entity::setAccountId);
        entity.setAmount(transaction.amount().amount());
        entity.setCurrency(transaction.amount().currency().getCurrencyCode());
        transaction.description().ifPresent(entity::setDescription);
        entity.setRawMerchant(transaction.merchant().raw());
        entity.setNormalizedMerchant(transaction.merchant().normalized());
        entity.setTransactionDate(transaction.transactionDate());
        entity.setSource(transaction.source().name());
        entity.setConfidenceLevel(transaction.confidenceLevel().name());
        entity.setDedupeFingerprint(transaction.dedupeFingerprint().value());
        transaction.walletLegacyFingerprint()
                .ifPresent(fp -> entity.setWalletLegacyFingerprint(fp.value()));
        transaction.categoryId().ifPresent(id -> entity.setCategoryId(id.value()));
        transaction.externalId().ifPresent(entity::setExternalId);
        transaction.location().ifPresent(entity::setLocation);
        transaction.cardType().ifPresent(entity::setCardType);
        entity.setCreatedAt(transaction.createdAt());
        entity.setUpdatedAt(transaction.updatedAt());
        return entity;
    }

    public static Category toDomain(CategoryEntity entity) {
        return new Category(
                CategoryId.of(entity.getId()),
                TenantId.of(entity.getTenantId()),
                entity.getSlug(),
                entity.getName(),
                entity.getIcon(),
                entity.getColor(),
                entity.getSortOrder(),
                entity.isSystem(),
                entity.getMonthlyBudget(),
                entity.getCreatedAt()
        );
    }

    public static CategoryEntity toEntity(Category category) {
        CategoryEntity entity = new CategoryEntity();
        entity.setId(category.id().value());
        entity.setTenantId(category.tenantId().value());
        entity.setSlug(category.slug());
        entity.setName(category.name());
        entity.setIcon(category.icon());
        entity.setColor(category.color());
        entity.setSortOrder(category.sortOrder());
        entity.setSystem(category.system());
        entity.setMonthlyBudget(category.monthlyBudget());
        entity.setCreatedAt(category.createdAt());
        return entity;
    }

    public static MerchantRule toDomain(MerchantRuleEntity entity) {
        return new MerchantRule(
                MerchantRuleId.of(entity.getId()),
                entity.getTenantId() == null ? null : TenantId.of(entity.getTenantId()),
                entity.getPattern(),
                entity.getNormalizedPattern(),
                MatchType.valueOf(entity.getMatchType()),
                CategoryId.of(entity.getCategoryId()),
                entity.getPriority(),
                entity.isEnabled(),
                entity.getCreatedAt()
        );
    }

    public static MerchantRuleEntity toEntity(MerchantRule rule) {
        MerchantRuleEntity entity = new MerchantRuleEntity();
        entity.setId(rule.id().value());
        rule.tenantId().ifPresent(t -> entity.setTenantId(t.value()));
        entity.setPattern(rule.pattern());
        entity.setNormalizedPattern(rule.normalizedPattern());
        entity.setMatchType(rule.matchType().name());
        entity.setCategoryId(rule.categoryId().value());
        entity.setPriority(rule.priority());
        entity.setEnabled(rule.enabled());
        entity.setCreatedAt(rule.createdAt());
        return entity;
    }
}
