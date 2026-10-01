package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import java.util.Optional;

public class UpdateTransactionCategoryUseCase {

    private static final Logger log = LoggerFactory.getLogger(UpdateTransactionCategoryUseCase.class);

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;
    private final CategoryRepository categoryRepository;
    private final LearnMerchantRuleUseCase learnMerchantRuleUseCase;

    public UpdateTransactionCategoryUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            CategoryRepository categoryRepository,
            LearnMerchantRuleUseCase learnMerchantRuleUseCase
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
        this.categoryRepository = categoryRepository;
        this.learnMerchantRuleUseCase = learnMerchantRuleUseCase;
    }

    public Optional<Transaction> updateCategory(String transactionId, String categoryId) {
        TenantId tenantId = tenantContext.currentTenantId();
        Optional<Transaction> existing = transactionRepository.findById(
                tenantId,
                TransactionId.parse(transactionId)
        );
        if (existing.isEmpty()) {
            return Optional.empty();
        }

        CategoryId newCategoryId = CategoryId.parse(categoryId);
        if (categoryRepository.findById(tenantId, newCategoryId).isEmpty()) {
            throw new IllegalArgumentException("Category not found");
        }

        Transaction transaction = existing.get();
        boolean wasUncategorized = transaction.categoryId().isEmpty();

        Transaction updated = transaction.withCategory(newCategoryId);
        Transaction saved = transactionRepository.save(updated);

        learnMerchantRuleUseCase.learnFromCategorization(
                tenantId,
                transaction.merchant(),
                newCategoryId,
                wasUncategorized
        );

        log.info(
                "Transaction category updated tenant={} transactionId={} categoryId={}",
                tenantId,
                transactionId,
                categoryId
        );
        return Optional.of(saved);
    }
}
