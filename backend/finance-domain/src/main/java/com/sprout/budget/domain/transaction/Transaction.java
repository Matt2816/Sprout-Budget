package com.sprout.budget.domain.transaction;

import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.tenant.TenantId;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Objects;
import java.util.Optional;
import java.util.UUID;

public final class Transaction {

    private final TransactionId id;
    private final TenantId tenantId;
    private final UUID accountId;
    private final Money amount;
    private final String description;
    private final MerchantName merchant;
    private final LocalDate transactionDate;
    private final TransactionSource source;
    private final ConfidenceLevel confidenceLevel;
    private final DedupeFingerprint dedupeFingerprint;
    private final DedupeFingerprint walletLegacyFingerprint;
    private final CategoryId categoryId;
    private final String externalId;
    private final String location;
    private final String cardType;
    private final Instant createdAt;
    private final Instant updatedAt;

    private Transaction(Builder builder) {
        this.id = Objects.requireNonNull(builder.id);
        this.tenantId = Objects.requireNonNull(builder.tenantId);
        this.accountId = builder.accountId;
        this.amount = Objects.requireNonNull(builder.amount);
        this.description = builder.description;
        this.merchant = Objects.requireNonNull(builder.merchant);
        this.transactionDate = Objects.requireNonNull(builder.transactionDate);
        this.source = Objects.requireNonNull(builder.source);
        this.confidenceLevel = Objects.requireNonNull(builder.confidenceLevel);
        this.dedupeFingerprint = Objects.requireNonNull(builder.dedupeFingerprint);
        this.walletLegacyFingerprint = builder.walletLegacyFingerprint;
        this.categoryId = builder.categoryId;
        this.externalId = builder.externalId;
        this.location = builder.location;
        this.cardType = builder.cardType;
        this.createdAt = Objects.requireNonNull(builder.createdAt);
        this.updatedAt = Objects.requireNonNull(builder.updatedAt);
    }

    public static Builder builder() {
        return new Builder();
    }

    public Transaction withCategory(CategoryId newCategoryId) {
        return toBuilder().categoryId(newCategoryId).updatedAt(Instant.now()).build();
    }

    public Builder toBuilder() {
        return new Builder()
                .id(id)
                .tenantId(tenantId)
                .accountId(accountId)
                .amount(amount)
                .description(description)
                .merchant(merchant)
                .transactionDate(transactionDate)
                .source(source)
                .confidenceLevel(confidenceLevel)
                .dedupeFingerprint(dedupeFingerprint)
                .walletLegacyFingerprint(walletLegacyFingerprint)
                .categoryId(categoryId)
                .externalId(externalId)
                .location(location)
                .cardType(cardType)
                .createdAt(createdAt)
                .updatedAt(updatedAt);
    }

    public TransactionId id() {
        return id;
    }

    public TenantId tenantId() {
        return tenantId;
    }

    public Optional<UUID> accountId() {
        return Optional.ofNullable(accountId);
    }

    public Money amount() {
        return amount;
    }

    public Optional<String> description() {
        return Optional.ofNullable(description);
    }

    public MerchantName merchant() {
        return merchant;
    }

    public LocalDate transactionDate() {
        return transactionDate;
    }

    public TransactionSource source() {
        return source;
    }

    public ConfidenceLevel confidenceLevel() {
        return confidenceLevel;
    }

    public DedupeFingerprint dedupeFingerprint() {
        return dedupeFingerprint;
    }

    public Optional<DedupeFingerprint> walletLegacyFingerprint() {
        return Optional.ofNullable(walletLegacyFingerprint);
    }

    public Optional<CategoryId> categoryId() {
        return Optional.ofNullable(categoryId);
    }

    public Optional<String> externalId() {
        return Optional.ofNullable(externalId);
    }

    public Optional<String> location() {
        return Optional.ofNullable(location);
    }

    public Optional<String> cardType() {
        return Optional.ofNullable(cardType);
    }

    public Instant createdAt() {
        return createdAt;
    }

    public Instant updatedAt() {
        return updatedAt;
    }

    public static final class Builder {
        private TransactionId id;
        private TenantId tenantId;
        private UUID accountId;
        private Money amount;
        private String description;
        private MerchantName merchant;
        private LocalDate transactionDate;
        private TransactionSource source;
        private ConfidenceLevel confidenceLevel = ConfidenceLevel.HIGH;
        private DedupeFingerprint dedupeFingerprint;
        private DedupeFingerprint walletLegacyFingerprint;
        private CategoryId categoryId;
        private String externalId;
        private String location;
        private String cardType;
        private Instant createdAt = Instant.now();
        private Instant updatedAt = Instant.now();

        public Builder id(TransactionId id) {
            this.id = id;
            return this;
        }

        public Builder tenantId(TenantId tenantId) {
            this.tenantId = tenantId;
            return this;
        }

        public Builder accountId(UUID accountId) {
            this.accountId = accountId;
            return this;
        }

        public Builder amount(Money amount) {
            this.amount = amount;
            return this;
        }

        public Builder description(String description) {
            this.description = description;
            return this;
        }

        public Builder merchant(MerchantName merchant) {
            this.merchant = merchant;
            return this;
        }

        public Builder transactionDate(LocalDate transactionDate) {
            this.transactionDate = transactionDate;
            return this;
        }

        public Builder source(TransactionSource source) {
            this.source = source;
            return this;
        }

        public Builder confidenceLevel(ConfidenceLevel confidenceLevel) {
            this.confidenceLevel = confidenceLevel;
            return this;
        }

        public Builder dedupeFingerprint(DedupeFingerprint dedupeFingerprint) {
            this.dedupeFingerprint = dedupeFingerprint;
            return this;
        }

        public Builder walletLegacyFingerprint(DedupeFingerprint walletLegacyFingerprint) {
            this.walletLegacyFingerprint = walletLegacyFingerprint;
            return this;
        }

        public Builder categoryId(CategoryId categoryId) {
            this.categoryId = categoryId;
            return this;
        }

        public Builder externalId(String externalId) {
            this.externalId = externalId;
            return this;
        }

        public Builder location(String location) {
            this.location = location;
            return this;
        }

        public Builder cardType(String cardType) {
            this.cardType = cardType;
            return this;
        }

        public Builder createdAt(Instant createdAt) {
            this.createdAt = createdAt;
            return this;
        }

        public Builder updatedAt(Instant updatedAt) {
            this.updatedAt = updatedAt;
            return this;
        }

        public Transaction build() {
            if (id == null) {
                id = TransactionId.generate();
            }
            return new Transaction(this);
        }
    }
}
