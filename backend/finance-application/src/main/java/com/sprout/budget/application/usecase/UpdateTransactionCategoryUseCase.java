package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;

import java.util.Optional;

public class UpdateTransactionCategoryUseCase {

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;
    private final CategoryRepository categoryRepository;

    public UpdateTransactionCategoryUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            CategoryRepository categoryRepository
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
        this.categoryRepository = categoryRepository;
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

        Transaction updated = existing.get().withCategory(newCategoryId);
        return Optional.of(transactionRepository.save(updated));
    }
}
