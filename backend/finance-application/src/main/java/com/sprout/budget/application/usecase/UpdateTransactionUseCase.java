package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.UpdateTransactionCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.exception.ConflictException;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.service.DedupeService;
import com.sprout.budget.domain.service.MerchantCategorizationService;
import com.sprout.budget.domain.service.MerchantNormalizer;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import java.time.Instant;
import java.util.List;
import java.util.Optional;

public class UpdateTransactionUseCase {

    private static final Logger log = LoggerFactory.getLogger(UpdateTransactionUseCase.class);

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;
    private final CategoryRepository categoryRepository;
    private final MerchantRuleRepository merchantRuleRepository;
    private final MerchantNormalizer merchantNormalizer;
    private final DedupeService dedupeService;
    private final MerchantCategorizationService categorizationService;
    private final CurrencyResolver currencyResolver;
    private final LearnMerchantRuleUseCase learnMerchantRuleUseCase;

    public UpdateTransactionUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            CategoryRepository categoryRepository,
            MerchantRuleRepository merchantRuleRepository,
            MerchantNormalizer merchantNormalizer,
            DedupeService dedupeService,
            MerchantCategorizationService categorizationService,
            CurrencyResolver currencyResolver,
            LearnMerchantRuleUseCase learnMerchantRuleUseCase
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
        this.categoryRepository = categoryRepository;
        this.merchantRuleRepository = merchantRuleRepository;
        this.merchantNormalizer = merchantNormalizer;
        this.dedupeService = dedupeService;
        this.categorizationService = categorizationService;
        this.currencyResolver = currencyResolver;
        this.learnMerchantRuleUseCase = learnMerchantRuleUseCase;
    }

    public Optional<Transaction> update(String transactionId, UpdateTransactionCommand command) {
        TenantId tenantId = tenantContext.currentTenantId();
        Optional<Transaction> existingOpt = transactionRepository.findById(
                tenantId,
                TransactionId.parse(transactionId)
        );
        if (existingOpt.isEmpty()) {
            return Optional.empty();
        }

        Transaction existing = existingOpt.get();
        boolean wasUncategorized = existing.categoryId().isEmpty();
        String merchant = command.merchant() != null ? command.merchant() : existing.merchant().raw();
        Money money = resolveUpdatedAmount(command, existing.amount());
        var transactionDate = command.transactionDate() != null
                ? command.transactionDate()
                : existing.transactionDate();
        var source = command.source() != null ? command.source() : existing.source();
        var confidenceLevel = command.confidenceLevel() != null
                ? command.confidenceLevel()
                : existing.confidenceLevel();
        String description = command.description() != null
                ? command.description()
                : existing.description().orElse(null);
        String externalId = command.externalId() != null
                ? command.externalId()
                : existing.externalId().orElse(null);
        String location = command.location() != null
                ? command.location()
                : existing.location().orElse(null);
        String cardType = command.cardType() != null
                ? command.cardType()
                : existing.cardType().orElse(null);
        var accountId = command.accountId() != null
                ? command.accountId()
                : existing.accountId().orElse(null);

        String normalized = merchantNormalizer.normalize(merchant);
        MerchantName merchantName = MerchantName.of(merchant, normalized);

        CategoryId categoryId;
        if (command.explicitCategoryId() != null) {
            if (categoryRepository.findById(tenantId, command.explicitCategoryId()).isEmpty()) {
                throw new IllegalArgumentException("Category not found");
            }
            categoryId = command.explicitCategoryId();
        } else if (command.recategorize()
                || !merchant.equalsIgnoreCase(existing.merchant().raw())) {
            List<MerchantRule> rules = merchantRuleRepository.findActiveForTenant(tenantId);
            categoryId = categorizationService.categorize(merchantName, rules).orElse(null);
        } else {
            categoryId = existing.categoryId().orElse(null);
        }

        DedupeFingerprint fingerprint = dedupeService.computeFingerprint(
                merchant,
                money,
                transactionDate,
                source,
                description,
                location
        );

        if (externalId != null && !externalId.isBlank()) {
            Optional<Transaction> externalCollision = transactionRepository.findByExternalId(tenantId, externalId);
            if (externalCollision.isPresent()
                    && !externalCollision.get().id().equals(existing.id())) {
                throw new ConflictException("Transaction with identical external id already exists");
            }
        }

        boolean contentCollision = transactionRepository.findAllByDedupeFingerprint(tenantId, fingerprint)
                .stream()
                .filter(candidate -> !candidate.id().equals(existing.id()))
                .anyMatch(candidate -> dedupeService.isContentDuplicate(candidate.externalId(), externalId));
        if (contentCollision) {
            throw new ConflictException("Transaction with identical details already exists");
        }

        Optional<DedupeFingerprint> walletLegacy = dedupeService.walletLegacyFingerprint(
                description,
                merchant,
                money,
                transactionDate,
                location
        );

        Transaction updated = existing.toBuilder()
                .accountId(accountId)
                .amount(money)
                .description(description)
                .merchant(merchantName)
                .transactionDate(transactionDate)
                .source(source)
                .confidenceLevel(confidenceLevel)
                .dedupeFingerprint(fingerprint)
                .walletLegacyFingerprint(walletLegacy.orElse(null))
                .categoryId(categoryId)
                .externalId(externalId)
                .location(location)
                .cardType(cardType)
                .updatedAt(Instant.now())
                .build();

        Transaction saved = transactionRepository.save(updated);

        if (command.explicitCategoryId() != null && wasUncategorized && categoryId != null) {
            learnMerchantRuleUseCase.learnFromCategorization(
                    tenantId,
                    merchantName,
                    categoryId,
                    true
            );
        }

        log.info("Transaction updated tenant={} transactionId={}", tenantId, transactionId);
        return Optional.of(saved);
    }

    private Money resolveUpdatedAmount(UpdateTransactionCommand command, Money existingAmount) {
        if (command.amount() == null) {
            return existingAmount;
        }
        if (command.currency() != null && !command.currency().isBlank()) {
            return currencyResolver.toMoney(command.amount(), command.currency());
        }
        return new Money(command.amount(), existingAmount.currency());
    }
}
