package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.transaction.TransactionId;

public class DeleteTransactionUseCase {

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;

    public DeleteTransactionUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
    }

    public boolean delete(String transactionId) {
        return transactionRepository.delete(
                tenantContext.currentTenantId(),
                TransactionId.parse(transactionId)
        );
    }
}
